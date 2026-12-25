package net.sakurabit.japanstationmap.core.data

import java.io.File
import java.io.IOException
import kotlin.coroutines.cancellation.CancellationException
import kotlin.time.Duration.Companion.milliseconds
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Deferred
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.async
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext

typealias PhotoFetch = suspend (url: String) -> ByteArray

class PhotoResponseException(val status: Int) : IOException("HTTP $status")

class PhotoStore(
    private val directory: File,
    private val policy: PhotoCachePolicy = PhotoCachePolicy.standard,
    private val now: () -> Long = System::currentTimeMillis,
    private val fetch: PhotoFetch,
) {
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.IO)
    private val mutex = Mutex()
    private val inFlight = mutableMapOf<String, Deferred<ByteArray>>()
    private val entries: MutableMap<String, PhotoCacheEntry> by lazy {
        directory.mkdirs()
        PhotoIndex.read(file(PhotoIndex.NAME)).toMutableMap()
    }

    suspend fun data(url: String): ByteArray {
        val name = PhotoCacheKey.fileName(url)
        val (saved, download) = guarded {
            val entry = entries[name]
            val saved = entry?.let { saved(name) }
            saved to if (saved != null && entry.isFresh(now(), policy)) null else download(url, name)
        }
        return try {
            download?.await() ?: used(checkNotNull(saved), name)
        } catch (cancellation: CancellationException) {
            throw cancellation
        } catch (error: Exception) {
            used(saved ?: throw error, name)
        }
    }

    suspend fun entry(url: String): PhotoCacheEntry? = guarded { entries[PhotoCacheKey.fileName(url)] }

    suspend fun purge() = guarded {
        val date = now()
        entries.filterValues { it.hasFile && !it.isFresh(date, policy) }.keys.forEach(::dropFile)
        entries.values.removeAll { !it.hasFile && (date - it.lastUsed).milliseconds >= policy.forgetAfter }
        limitPermanentFiles()
        saveIndex()
    }

    internal suspend fun count(): Int = guarded { entries.size }

    private suspend fun <Value> guarded(action: () -> Value): Value =
        withContext(Dispatchers.IO) { mutex.withLock { action() } }

    private suspend fun used(data: ByteArray, name: String): ByteArray = guarded {
        entries.computeIfPresent(name) { _, entry -> entry.copy(lastUsed = now()) }
        saveIndex()
        data
    }

    private fun download(url: String, name: String): Deferred<ByteArray> = inFlight.getOrPut(url) {
        scope.async {
            val result = runCatching { fetch(url) }
            guarded {
                result.onSuccess { store(it, name) }
                inFlight.remove(url)
            }
            result.getOrThrow()
        }
    }

    private fun store(data: ByteArray, name: String) {
        val date = now()
        val downloads = (entries[name]?.downloads ?: 0) + 1
        if (!write(data, name)) return
        entries[name] = PhotoCacheEntry(
            downloads = downloads,
            savedAt = date,
            lastUsed = date,
            bytes = data.size,
            isPermanent = entries[name]?.isPermanent == true || downloads >= policy.downloadsToKeep,
        )
        limitPermanentFiles()
        saveIndex()
    }

    private fun limitPermanentFiles() {
        val permanent = entries.filterValues { it.isPermanent && it.hasFile }.toList().sortedBy { it.second.lastUsed }
        var total = permanent.sumOf { (_, entry) -> entry.bytes.toLong() }
        for ((name, entry) in permanent) {
            if (total <= policy.permanentByteLimit) return
            total -= entry.bytes
            entries[name] = entry.copy(isPermanent = false, downloads = 0, savedAt = now())
        }
    }

    private fun dropFile(name: String) {
        file(name).delete()
        entries.computeIfPresent(name) { _, entry -> entry.copy(savedAt = null, bytes = 0) }
    }

    private fun saved(name: String): ByteArray? =
        try {
            file(name).readBytes()
        } catch (_: IOException) {
            null
        }

    private fun saveIndex() {
        write(PhotoIndex.text(entries).encodeToByteArray(), PhotoIndex.NAME)
    }

    private fun write(data: ByteArray, name: String): Boolean =
        try {
            val draft = file("$name.part")
            draft.writeBytes(data)
            draft.renameTo(file(name))
        } catch (_: IOException) {
            false
        }

    private fun file(name: String): File = File(directory, name)
}

package net.sakurabit.japanstationmap.core.data

import java.io.File
import java.io.IOException
import java.net.ServerSocket
import java.nio.file.Files
import kotlin.concurrent.thread
import kotlin.time.Duration
import kotlin.time.Duration.Companion.days
import kotlin.time.Duration.Companion.hours
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.async
import kotlinx.coroutines.awaitAll
import kotlinx.coroutines.cancelAndJoin
import kotlinx.coroutines.runBlocking
import kotlinx.coroutines.yield
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test

class PhotoStoreTest {
    private val photo = "https://upload.wikimedia.org/commons/kyoto.jpg"
    private val other = "https://upload.wikimedia.org/commons/toji.jpg"
    private val directory = File(Files.createTempDirectory("photos").toFile(), "Photos")
    private val downloads = mutableListOf<String>()
    private var now = 1_800_000_000_000L
    private var isOffline = false

    private fun store(policy: PhotoCachePolicy = PhotoCachePolicy.standard, gate: suspend () -> Unit = {}) =
        PhotoStore(directory, policy, { now }) { url ->
            gate()
            synchronized(downloads) { downloads += url }
            if (isOffline) throw IOException("offline")
            if (url.endsWith("missing.jpg")) throw PhotoResponseException(404)
            "${url.substringAfterLast('/')} #${downloads.count { it == url }}".encodeToByteArray()
        }

    private fun advance(time: Duration) {
        now += time.inWholeMilliseconds
    }

    private suspend fun PhotoStore.text(url: String): String = data(url).decodeToString()

    @Test
    fun aLoadedPhotoIsServedFromTheDeviceForThreeDays() = runBlocking {
        val store = store()
        val first = store.text(photo)
        advance(3.days - 1.hours)
        assertEquals(first, store.text(photo))
        assertEquals(1, downloads.size)
    }

    @Test
    fun aTemporaryPhotoIsDownloadedAgainAfterThreeDays() = runBlocking {
        val store = store()
        store.data(photo)
        advance(3.days)
        assertEquals("kyoto.jpg #2", store.text(photo))
        assertEquals(false, store.entry(photo)?.isPermanent)
    }

    @Test
    fun aPhotoDownloadedMoreThanTwiceIsKeptForGood() = runBlocking {
        val store = store()
        repeat(3) {
            store.data(photo)
            advance(4.days)
        }
        assertEquals(3, store.entry(photo)?.downloads)
        assertEquals(true, store.entry(photo)?.isPermanent)
        advance(365.days)
        store.purge()
        store.data(photo)
        assertEquals(3, downloads.size)
    }

    @Test
    fun purgeDeletesExpiredFilesButRemembersTheCount() = runBlocking {
        val store = store()
        store.data(photo)
        advance(4.days)
        store.purge()
        val entry = checkNotNull(store.entry(photo))
        assertTrue(!entry.hasFile)
        assertEquals(1, entry.downloads)
        assertTrue(!File(directory, PhotoCacheKey.fileName(photo)).exists())
        assertEquals(entry, store().entry(photo))
    }

    @Test
    fun purgeForgetsPhotosNotSeenForAMonth() = runBlocking {
        val store = store()
        store.data(photo)
        advance(31.days)
        store.purge()
        assertNull(store.entry(photo))
    }

    @Test
    fun theCacheSurvivesARestart() = runBlocking {
        store().data(photo)
        val reopened = store()
        reopened.data(photo)
        assertEquals(1, downloads.size)
        assertEquals(1, reopened.entry(photo)?.downloads)
    }

    @Test
    fun permanentPhotosOverTheLimitGoBackToTemporary() = runBlocking {
        val store = store(PhotoCachePolicy(1.days, downloadsToKeep = 1, permanentByteLimit = 20, forgetAfter = 30.days))
        store.data(photo)
        advance(1.hours)
        store.data(other)
        assertEquals(false, store.entry(photo)?.isPermanent)
        assertEquals(0, store.entry(photo)?.downloads)
        assertEquals(true, store.entry(other)?.isPermanent)
    }

    @Test
    fun offlineAnOutOfDatePhotoStillShowsFromTheDevice() = runBlocking {
        val store = store()
        val first = store.text(photo)
        advance(4.days)
        isOffline = true
        assertEquals(first, store.text(photo))
        assertEquals(2, downloads.size)
        assertEquals(now, store.entry(photo)?.lastUsed)
    }

    @Test
    fun aFailedDownloadStoresNothing() {
        val store = store()
        val missing = "https://upload.wikimedia.org/commons/missing.jpg"
        val error = assertThrows(PhotoResponseException::class.java) { runBlocking { store.data(missing) } }
        assertEquals(404, error.status)
        isOffline = true
        assertThrows(IOException::class.java) { runBlocking { store.data(photo) } }
        assertEquals(0, runBlocking { store.count() })
    }

    @Test
    fun twoViewsAskingAtOnceShareOneDownload() = runBlocking {
        val gate = CompletableDeferred<Unit>()
        val store = store { gate.await() }
        val asked = List(2) { async { store.text(photo) } }
        repeat(20) { yield() }
        gate.complete(Unit)
        assertEquals(1, asked.awaitAll().toSet().size)
        assertEquals(1, downloads.size)
    }

    @Test
    fun aViewThatLeavesDoesNotStopTheDownload() = runBlocking {
        val gate = CompletableDeferred<Unit>()
        val started = CompletableDeferred<Unit>()
        val store = store {
            started.complete(Unit)
            gate.await()
        }
        val leaving = async { store.data(photo) }
        started.await()
        val staying = async { store.text(photo) }
        leaving.cancelAndJoin()
        gate.complete(Unit)
        assertEquals("kyoto.jpg #1", staying.await())
        assertEquals("kyoto.jpg #1", store.text(photo))
        assertEquals(1, downloads.size)
    }

    @Test
    fun aDamagedIndexStartsEmpty() = runBlocking {
        directory.mkdirs()
        for (text in listOf("not json", "[]", "{\"a\": 1}", "{\"a\": {}}", "{\"a\": {\"downloads\": \"x\"}}")) {
            File(directory, "index.json").writeText(text)
            assertEquals(text, 0, store().count())
        }
        val store = store()
        store.data(photo)
        assertEquals(1, store.entry(photo)?.downloads)
    }

    @Test
    fun aCacheThatCannotWriteStillShowsThePhoto() = runBlocking {
        directory.writeText("")
        val store = store()
        assertEquals("kyoto.jpg #1", store.text(photo))
        assertNull(store.entry(photo))
    }

    @Test
    fun fileNamesAreTheOnesOfTheIPhone() {
        assertEquals("cbf29ce484222325.img", PhotoCacheKey.fileName(""))
        assertEquals("af63dc4c8601ec8c.img", PhotoCacheKey.fileName("a"))
        assertNotEquals(PhotoCacheKey.fileName(photo), PhotoCacheKey.fileName(other))
    }

    @Test
    fun theConnectionComingBackAsksForAnotherTry() {
        val retry = PhotoRetry()
        retry.connectionChanged(isOnline = true)
        assertEquals(0, retry.round.value)
        repeat(2) { retry.connectionChanged(isOnline = false) }
        assertEquals(0, retry.round.value)
        repeat(2) { retry.connectionChanged(isOnline = true) }
        assertEquals(1, retry.round.value)
        retry.again()
        assertEquals(2, retry.round.value)
    }

    private fun answering(status: String, body: String, check: suspend (String) -> Unit): String {
        val request = StringBuilder()
        ServerSocket(0).use { server ->
            val answer = thread {
                server.accept().use { socket ->
                    val lines = socket.getInputStream().bufferedReader().lineSequence()
                    lines.takeWhile { it.isNotEmpty() }.forEach(request::appendLine)
                    val head = "HTTP/1.1 $status\r\nContent-Length: ${body.length}\r\nConnection: close\r\n\r\n"
                    socket.getOutputStream().write((head + body).encodeToByteArray())
                }
            }
            runBlocking { check("http://127.0.0.1:${server.localPort}/a.jpg") }
            answer.join()
        }
        return request.toString()
    }

    @Test
    fun aDownloadSaysWhoAsksAndReturnsTheBytes() {
        val request = answering("200 OK", "photo") { url ->
            assertArrayEquals("photo".encodeToByteArray(), PhotoDownload.fetch(url))
        }
        assertTrue(request, "User-Agent: ${PhotoDownload.USER_AGENT}" in request)
    }

    @Test
    fun aRefusedDownloadCarriesItsStatus() {
        answering("404 Not Found", "") { url ->
            val error = assertThrows(PhotoResponseException::class.java) { runBlocking { PhotoDownload.fetch(url) } }
            assertEquals(404, error.status)
        }
    }

    @Test
    fun theLiveStoreKeepsItsPhotosInTheirOwnFolder() = runBlocking {
        val caches = Files.createTempDirectory("caches").toFile()
        PhotoDownload.liveStore(caches).purge()
        assertTrue(File(caches, "Photos/index.json").exists())
    }
}

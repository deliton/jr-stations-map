package net.sakurabit.japanstationmap.core.data

import kotlin.time.Duration
import kotlin.time.Duration.Companion.days
import kotlin.time.Duration.Companion.milliseconds

data class PhotoCachePolicy(
    val lifetime: Duration,
    val downloadsToKeep: Int,
    val permanentByteLimit: Long,
    val forgetAfter: Duration,
) {
    companion object {
        val standard = PhotoCachePolicy(
            lifetime = 3.days,
            downloadsToKeep = 3,
            permanentByteLimit = 200L * 1024 * 1024,
            forgetAfter = 30.days,
        )
    }
}

data class PhotoCacheEntry(
    val downloads: Int,
    val savedAt: Long?,
    val lastUsed: Long,
    val bytes: Int,
    val isPermanent: Boolean,
) {
    val hasFile: Boolean get() = savedAt != null

    fun isFresh(at: Long, policy: PhotoCachePolicy): Boolean =
        savedAt != null && (isPermanent || (at - savedAt).milliseconds < policy.lifetime)
}

object PhotoCacheKey {
    private const val SEED = 0xcbf29ce484222325uL
    private const val PRIME = 0x100000001b3uL
    private const val HEXADECIMAL = 16

    fun fileName(url: String): String {
        val hash = url.encodeToByteArray().fold(SEED) { hash, byte -> (hash xor byte.toUByte().toULong()) * PRIME }
        return hash.toString(HEXADECIMAL) + ".img"
    }
}

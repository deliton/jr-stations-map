package net.sakurabit.japanstationmap.core.data

import java.io.File
import java.net.HttpURLConnection
import java.net.URI
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

object PhotoDownload {
    const val USER_AGENT = "JRStationsMap/1.0 (https://github.com/deliton/jr-stations-map)"
    private const val FOLDER = "Photos"
    private const val TIMEOUT_MILLISECONDS = 60_000
    private val accepted = 200..299

    suspend fun fetch(url: String): ByteArray = withContext(Dispatchers.IO) {
        val connection = URI(url).toURL().openConnection() as HttpURLConnection
        try {
            connection.connectTimeout = TIMEOUT_MILLISECONDS
            connection.readTimeout = TIMEOUT_MILLISECONDS
            connection.setRequestProperty("User-Agent", USER_AGENT)
            check(connection.responseCode)
            connection.inputStream.use { it.readBytes() }
        } finally {
            connection.disconnect()
        }
    }

    fun check(status: Int) {
        if (status !in accepted) throw PhotoResponseException(status)
    }

    fun liveStore(cacheDirectory: File): PhotoStore = PhotoStore(File(cacheDirectory, FOLDER), fetch = ::fetch)
}

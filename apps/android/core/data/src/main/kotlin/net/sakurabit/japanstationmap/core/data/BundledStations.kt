package net.sakurabit.japanstationmap.core.data

import android.content.Context
import java.io.File
import java.io.IOException
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext

class BundledStations(context: Context) {
    private val assets = context.assets
    private val directory = File(context.noBackupFilesDir, StationFile.NAME)

    suspend fun library(): StationLibrary = StationLibrary(file())

    suspend fun map(): StationDatabase = StationDatabase(file())

    suspend fun file(): File = installing.withLock { withContext(Dispatchers.IO) { stations().install() } }

    private fun stations(): StationFile =
        StationFile(directory, version()) { assets.open("${StationFile.NAME}.sqlite") }

    private fun version(): String =
        try {
            assets.open("${StationFile.NAME}.version").use { it.reader().readText().trim() }
        } catch (_: IOException) {
            throw StationDatabaseException.Open("${StationFile.NAME}.sqlite is not in the app")
        }

    private companion object {
        val installing = Mutex()
    }
}

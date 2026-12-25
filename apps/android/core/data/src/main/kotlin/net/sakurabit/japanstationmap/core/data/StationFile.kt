package net.sakurabit.japanstationmap.core.data

import java.io.File
import java.io.FileOutputStream
import java.io.IOException
import java.io.InputStream

class StationFile(
    private val directory: File,
    private val version: String,
    private val open: () -> InputStream,
) {
    val installed: File = File(directory, "$NAME-$version.sqlite")

    @Synchronized
    fun install(): File {
        if (installed.exists()) return installed
        try {
            directory.mkdirs()
            directory.listFiles().orEmpty().forEach { it.delete() }
            copy(File(directory, "$NAME-$version.part"))
        } catch (error: IOException) {
            throw StationDatabaseException.Open(error.message.orEmpty())
        }
        return installed
    }

    private fun copy(draft: File) {
        FileOutputStream(draft).use { output ->
            open().use { it.copyTo(output, BUFFER) }
            output.fd.sync()
        }
        if (!draft.renameTo(installed)) throw IOException("$draft cannot be renamed")
    }

    companion object {
        const val NAME = "jr-stations"
        private const val BUFFER = 1024 * 1024
    }
}

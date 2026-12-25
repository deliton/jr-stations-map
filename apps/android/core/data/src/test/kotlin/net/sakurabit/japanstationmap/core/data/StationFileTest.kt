package net.sakurabit.japanstationmap.core.data

import java.io.ByteArrayInputStream
import java.io.File
import java.io.IOException
import java.nio.file.Files
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test

class StationFileTest {
    private val directory = File(Files.createTempDirectory("stations").toFile(), "jr-stations")
    private var copies = 0

    private fun file(version: String): StationFile = StationFile(directory, version) {
        copies += 1
        ByteArrayInputStream("data $version".encodeToByteArray())
    }

    @Test
    fun theDatabaseIsCopiedOnce() {
        val first = file("a").install()
        assertEquals("data a", first.readText())
        assertEquals(first, file("a").install())
        assertEquals(1, copies)
    }

    @Test
    fun aNewVersionReplacesTheOldOne() {
        file("a").install()
        val second = file("b").install()
        assertEquals("data b", second.readText())
        assertEquals(listOf(second.name), directory.list().orEmpty().toList())
    }

    @Test
    fun aCopyCutShortIsMadeAgain() {
        directory.mkdirs()
        File(directory, "jr-stations-a.part").writeText("da")
        val broken = StationFile(directory, "a") { throw IOException("full") }
        val error = assertThrows(StationDatabaseException.Open::class.java) { broken.install() }
        assertEquals("full", error.message)
        assertTrue(!broken.installed.exists())
        assertEquals("data a", file("a").install().readText())
        assertEquals(1, directory.list().orEmpty().size)
    }
}

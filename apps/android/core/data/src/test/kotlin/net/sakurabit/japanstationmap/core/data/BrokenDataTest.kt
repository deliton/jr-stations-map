package net.sakurabit.japanstationmap.core.data

import java.io.File
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [36])
class BrokenDataTest {
    private fun <Value> read(action: (StationConnection) -> Value): Value =
        StationConnection(FixtureDatabase.empty()).use(action)

    @Test
    fun missingFileFailsToOpen() {
        val error = assertThrows(StationDatabaseException.Open::class.java) {
            StationLibrary(File("/nonexistent/jr-stations.sqlite"))
        }
        assertEquals("Error code: 14", error.message)
    }

    @Test
    fun databaseWithoutTablesFailsToQuery() {
        val error = assertThrows(StationDatabaseException.Query::class.java) {
            StationDatabase(FixtureDatabase.empty()).use { runBlocking { it.stations(StationLanguage.English) } }
        }
        assertEquals("no such table: station", error.message)
    }

    @Test
    fun brokenQueriesSayWhy() {
        val stepping = assertThrows(StationDatabaseException.Query::class.java) {
            read { it.rows("SELECT abs(-9223372036854775807 - 1)") { 0 } }
        }
        assertEquals("integer overflow", stepping.message)
        val preparing = assertThrows(StationDatabaseException.Query::class.java) { read { it.rows("SELEC 1") { 0 } } }
        assertEquals("near \"SELEC\": syntax error", preparing.message)
    }
}

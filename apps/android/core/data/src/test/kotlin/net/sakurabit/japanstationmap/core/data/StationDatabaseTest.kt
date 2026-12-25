package net.sakurabit.japanstationmap.core.data

import kotlin.math.abs
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test

class StationDatabaseTest {
    private val start = MapRegion(Coordinate(34.9858, 135.7588), 0.14, 0.14)

    private fun record(id: String): StationRecord = Bundled.ranked.first { it.id == id }

    @Test
    fun bundledDatabaseListsTheStationsAroundKyoto() {
        val around = Bundled.ranked.filter { it.place in StationArea(start) }
        assertTrue(Bundled.ranked.size > 4000)
        assertTrue(around.size > 10)
        assertEquals("京都駅", around.first().title)
    }

    @Test
    fun englishTitlesAreTheTranslation() = runBlocking {
        assertTrue(Bundled.map.stations(StationLanguage.English).any { it.title == "Kyōto Station" })
    }

    @Test
    fun japaneseOnlyForJapanesePhones() {
        assertEquals(StationLanguage.Japanese, StationLanguage.preferred(listOf("ja-JP", "en-US")))
        assertEquals(StationLanguage.English, StationLanguage.preferred(listOf("en-GB", "ja-JP")))
        assertEquals(StationLanguage.English, StationLanguage.preferred(listOf("pt-BR", "en-US")))
        assertEquals(StationLanguage.Japanese, StationLanguage.preferred(listOf("pt-BR", "ja-JP")))
        assertEquals(StationLanguage.English, StationLanguage.preferred(listOf("pt-BR")))
        assertEquals(StationLanguage.English, StationLanguage.preferred(emptyList()))
    }

    @Test
    fun theBusiestInterchangeComesFirstAndIsNeverHidden() {
        assertEquals("東京駅", Bundled.ranked.first().title)
        assertEquals(Double.POSITIVE_INFINITY, Bundled.ranked.first().clearance, 0.0)
        assertTrue(Bundled.ranked.drop(1).all { it.clearance.isFinite() })
    }

    @Test
    fun aStationCarriesTheColoursOfItsLines() {
        assertEquals(listOf("FFD700"), record("Q800953").lineColors)
        assertEquals(listOf("9ACD32"), record("Q375154").lineColors)
        assertEquals(listOf("00BFFF", "F68B1E", "FFD400"), record("Q80562").lineColors)
        assertEquals(listOf("0000CD", "0072BC", "878DDC", "B67C2B"), record("Q801046").lineColors)
    }

    @Test
    fun aStationOfTwoLinesInOneColourIsStillAnInterchange() {
        for (station in listOf("Q848232", "Q871547").map(::record)) {
            assertEquals(1, station.lineColors.size)
            assertEquals(2, station.lineCount)
        }
        assertEquals(1, record("Q15629351").lineCount)
    }

    @Test
    fun theStopsOfTheShinkansenAreMarked() {
        val (stops, others) = Bundled.ranked.partition { it.isShinkansenStop }
        assertTrue(stops.size in 91..119)
        assertTrue(record("Q801046").isShinkansenStop && !record("Q800953").isShinkansenStop)
        assertTrue(stops.all { it.tagClearance > 0 })
        assertTrue(others.all { it.tagClearance == 0.0 })
    }

    @Test
    fun everyPinStandsOnATrack() = runBlocking {
        val area = StationArea(start.copy(latitudeSpan = 0.1, longitudeSpan = 0.1))
        val tracks = Bundled.map.linePaths(LineDetail.Near, area.widened(1.0)).map { it.coordinates }
        val single = Bundled.ranked.filter { it.place in area && it.lineColors.size == 1 }
        assertTrue(single.size > 5)
        for (station in single) {
            val away = tracks.minOf { TraceGeometry.project(station.place, it).distance }
            assertTrue("${station.title} is $away m from its track", away < 15)
        }
    }

    @Test
    fun aTrackThatIsKnownIsNotReadAgain() = runBlocking {
        val area = StationArea(start)
        val first = Bundled.map.linePaths(LineDetail.Near, area)
        val again = Bundled.map.linePaths(LineDetail.Near, area, first.associateBy { it.id })
        assertTrue(first.isNotEmpty())
        assertTrue(first.zip(again).all { (path, same) -> path === same })
    }

    @Test
    fun theDetailFollowsTheSpanOfTheMap() {
        val details = listOf(0.1, 0.2, 0.21, 1.0, 1.1).map { LineDetail.fitting(start.copy(latitudeSpan = it)) }
        val expected =
            listOf(LineDetail.Near, LineDetail.Near, LineDetail.Close, LineDetail.Close, LineDetail.Overview)
        assertEquals(expected, details)
        assertEquals(listOf(0, 10, 14), LineDetail.entries.map { it.level })
    }

    @Test
    fun lanesAreReadFromTheirMarks() {
        assertEquals(listOf(LaneMark(0, -0.5), LaneMark(12, 1.0)), LaneMark.parse("0:-0.5 12:1"))
        assertEquals(emptyList<LaneMark>(), LaneMark.parse(null))
        assertEquals(listOf(LaneMark(3, 0.5)), LaneMark.parse("x:1 3:0.5 4 5:y"))
    }

    @Test
    fun areaSpansTheRegion() {
        val area = StationArea(start)
        assertEquals(0.14, area.north - area.south, 1e-9)
        assertEquals(0.14, area.east - area.west, 1e-9)
        assertEquals(0.28, area.widened(0.5).let { it.north - it.south }, 1e-9)
    }

    @Test
    fun databaseWithoutTablesFailsToQuery() {
        val error = assertThrows(StationDatabaseException.Query::class.java) {
            StationDatabase(FixtureDatabase.empty()).use { runBlocking { it.stations(StationLanguage.English) } }
        }
        assertEquals("no such table: station", error.message)
    }
}

class StationConnectionTest {
    private fun <Value> read(action: (StationConnection) -> Value): Value =
        StationConnection(FixtureDatabase.empty()).use(action)

    @Test
    fun nullTextReadsAsEmpty() {
        assertEquals(listOf("", "Kyoto"), read { it.rows("SELECT NULL UNION ALL SELECT 'Kyoto'") { row -> row.text(0) } })
    }

    @Test
    fun numbersAndNullsReadAsOptionals() {
        val row = read { database ->
            database.first("SELECT 1.5, NULL, 3, NULL") { row ->
                listOf(row.optionalReal(0), row.optionalReal(1), row.optionalInteger(2), row.optionalInteger(3))
            }
        }
        assertEquals(listOf(1.5, null, 3, null), row)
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

    @Test
    fun anEmptyFileHasNoVersionOrColumns() {
        assertEquals(0, read { it.userVersion })
        assertTrue(read { it.columns("place") }.isEmpty())
        assertNull(read { it.first("SELECT 1 WHERE 0") { row -> row.integer(0) } })
    }
}

class StationDensityTest {
    private val spans = listOf(20.0, 5.0, 1.6, 0.8, 0.4, 0.2, 0.1)

    private fun scale(span: Double): Double =
        StationDensity.scale(MapRegion(Coordinate(34.9858, 135.7588), span, span), width = 393.0)

    private fun shown(scale: Double): List<StationRecord> =
        Bundled.ranked.filter { it.clearance * scale >= StationDensity.SPACING }

    @Test
    fun eachStationKeepsTheDistanceToTheNearestOneThatOutranksItWhereBothShow() {
        val row = listOf(0.0, 1.0, 2.0, 3.0, 4.0).map { Coordinate(0.0, it) }
        val degrees = StationDensity.clearances(row).map { it * 360 }
        assertEquals(Double.POSITIVE_INFINITY, degrees.first(), 0.0)
        assertEquals(listOf(1L, 2L, 1L, 4L), degrees.drop(1).map(Math::round))
        assertTrue(StationDensity.clearances(emptyList()).isEmpty())
    }

    @Test
    fun theScaleIsTheSameWhicheverWayTheMapIsTurned() {
        val center = Coordinate(0.0, 0.0)
        assertEquals(400_000.0, StationDensity.scale(MapRegion(center, 0.36, 0.36), width = 400.0), 1e-6)
        val east = checkNotNull(StationDensity.scale(center, Coordinate(0.0, 0.09), apart = 100.0))
        val north = checkNotNull(StationDensity.scale(center, Coordinate(0.09, 0.0), apart = 100.0))
        assertEquals(400_000.0, east, 1e-3)
        assertEquals(400_000.0, north, 1.0)
        assertNull(StationDensity.scale(center, center, apart = 100.0))
    }

    @Test
    fun positionsGrowEastAndSouth() {
        val tokyo = StationDensity.position(Coordinate(35.68, 139.77))
        val osaka = StationDensity.position(Coordinate(34.70, 135.50))
        assertTrue(tokyo.x > osaka.x && tokyo.y < osaka.y)
        assertEquals(PlanePoint(0.5, 0.5), StationDensity.position(Coordinate(0.0, 0.0)))
        val turned = StationDensity.turned(PlanePoint(1.0, 0.0), by = 90.0)
        assertEquals(0.0, turned.x, 1e-12)
        assertEquals(-1.0, turned.y, 1e-12)
    }

    @Test
    fun noTwoStationsOnScreenAreCloserThanTheSpacing() {
        for (scale in spans.map(::scale)) {
            val points = shown(scale).map { StationDensity.position(it.place) }.sortedBy { it.x }
            assertTrue(points.isNotEmpty())
            for ((index, point) in points.withIndex()) {
                val close = points.drop(index + 1).takeWhile { (it.x - point.x) * scale < StationDensity.SPACING }
                val least = close.minOfOrNull { Math.hypot(it.x - point.x, it.y - point.y) * scale }
                assertTrue(least == null || least >= StationDensity.SPACING - 1e-6)
            }
        }
    }

    @Test
    fun zoomingInOnlyAddsStations() {
        val shown = spans.map { span -> shown(scale(span)).map { it.id }.toSet() }
        for ((far, near) in shown.zipWithNext()) assertTrue(near.containsAll(far) && near.size > far.size)
        assertTrue(abs(StationDensity.step * StationDensity.step - 2) < 1e-12)
    }
}

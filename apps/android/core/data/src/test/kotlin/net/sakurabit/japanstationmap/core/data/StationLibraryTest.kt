package net.sakurabit.japanstationmap.core.data

import java.io.File
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test

class StationLibraryTest {
    private val library = Bundled.library

    private suspend fun kyoto(): StationDetail = checkNotNull(library.station(Bundled.KYOTO))

    @Test
    fun datasetDescribesTheBundledData() = runBlocking {
        val info = library.dataset()
        assertTrue(info.schemaVersion >= 4)
        assertTrue(info.stationCount > 4000)
        assertNotNull(info.fetchedOn)
        assertTrue(info.hasPlaces)
    }

    @Test
    fun kyotoStationCarriesItsNamesCodesAndCompanies() = runBlocking {
        val station = kyoto()
        assertEquals(LocalizedText("京都駅", "Kyōto Station"), station.summary.name)
        assertEquals("きょうとえき", station.summary.reading)
        assertEquals("京都市下京区", station.summary.city?.japanese)
        assertEquals("Kyoto Prefecture", station.prefecture?.english)
        assertEquals(1877, station.openedYear)
        assertTrue("JR-A31" in station.codes)
        assertEquals(listOf("jr-central", "jr-west"), station.operators.map { it.id })
        assertTrue(station.about?.japanese.orEmpty().startsWith("京都駅は"))
        assertTrue(station.otherLines.any { it.lineName.japanese == "烏丸線" })
        assertNull(station.buildingYear)
    }

    @Test
    fun stationLinesUseTheNamesPeopleKnow() = runBlocking {
        val lines = kyoto().lines
        val names = lines.map { it.line.name.japanese }
        assertTrue(names.containsAll(listOf("JR京都線", "嵯峨野線", "奈良線")))
        assertTrue("東海道本線" !in names && "山陰本線" !in names)
        assertEquals("東海道新幹線", names.last())
        assertEquals("JR-D01", lines.first { it.line.name.japanese == "奈良線" }.code)
    }

    @Test
    fun maibaraKeepsJRCentralsTokaidoLineBesideTheBiwakoLine() = runBlocking {
        val lines = checkNotNull(library.station("Q801158")).lines
        val ids = lines.map { it.id }
        assertTrue("Q804135-jr-west" in ids && "Q1190152-jr-central" in ids)
        assertTrue("Q1190152-jr-west" !in ids && "Q1318747-jr-west" !in ids)
        val tokaido = lines.filter { it.line.name.japanese == "東海道本線" }
        assertEquals(listOf("東海旅客鉄道"), tokaido.map { it.line.operatorName.japanese })
    }

    @Test
    fun aLineWithItsOwnOfficialSectionIsShownAtItsStations() = runBlocking {
        val expected = mapOf(
            "Q800894" to "山手線",
            "Q801447" to "山手線",
            "Q1131139" to "JRゆめ咲線",
            "Q855755" to "学研都市線",
        )
        for ((id, line) in expected) {
            val found = checkNotNull(library.station(id)).lines.first { it.line.name.japanese == line }
            assertEquals(emptyList<LineSummary>(), library.line(found.id)?.covering)
        }
    }

    @Test
    fun unknownIdsFindNothing() = runBlocking {
        assertNull(library.station("none"))
        assertNull(library.line("none"))
        assertNull(library.place("none"))
        assertTrue(library.places("none").isEmpty())
        assertTrue(library.history("none").isEmpty)
    }

    @Test
    fun historyHasTheStationTimelineAndItsTown() = runBlocking {
        val history = library.history(Bundled.KYOTO)
        val years = history.events.map { it.year }
        assertEquals(1877, years.first())
        assertEquals(years.sorted(), years)
        val first = history.events.first()
        assertTrue("京都停車場" in first.text.japanese)
        assertEquals("S1", first.sourceId)
        val town = checkNotNull(history.town)
        assertEquals("Shimogyō Ward", town.name.english)
        assertEquals(1889, town.events.first().year)
        assertTrue(town.highlights.isNotEmpty() && town.sources.isNotEmpty())
        assertEquals(TownFact(town.name, town.highlights[0].text, town.sources[0]), TownFact.of(town))
        assertTrue(!history.isEmpty)
    }

    @Test
    fun sourcesKeepTheirAddressesAndLicence() = runBlocking {
        val source = library.history(Bundled.KYOTO).sources.first()
        assertEquals("S1", source.id)
        assertEquals("京都駅", source.title)
        assertEquals("CC BY-SA 4.0", source.license)
        assertTrue("ウィキペディア" in source.notice.japanese)
        assertTrue(source.url.orEmpty().startsWith("https://ja.wikipedia.org/"))
        assertTrue("action=history" in source.historyUrl.orEmpty())
        assertTrue(source.licenseUrl.orEmpty().startsWith("https://creativecommons.org/"))
    }

    @Test
    fun glossaryTermsHaveAReadingAndAnExplanation() = runBlocking {
        val term = library.history("Q5359644").glossary.first()
        assertEquals(LocalizedText("春日", "Kasuga"), term.term)
        assertNull(term.reading)
        assertTrue("Kasuga Shrine" in term.explanation.english)
    }

    @Test
    fun photosCarryTheirCredit() = runBlocking {
        val photo = kyoto().photos.first()
        assertEquals("663highland", photo.author)
        assertEquals("CC BY-SA 4.0", photo.license)
        assertTrue(photo.width > photo.height)
        assertTrue("京都駅" in photo.caption?.japanese.orEmpty())
        assertTrue("960px" in photo.url && "1920px" in photo.largeUrl.orEmpty())
        assertTrue(photo.sourceUrl.orEmpty().startsWith("https://commons.wikimedia.org/"))
    }

    @Test
    fun lineListsItsStationsInOrder() = runBlocking {
        val profile = checkNotNull(library.line(Bundled.NARA_LINE))
        assertEquals("Nara Line", profile.line.name.english)
        assertEquals("JR West", profile.line.operatorName.english)
        assertEquals("奈良", profile.line.towardEnd?.japanese)
        assertEquals(Bundled.KYOTO, profile.stops.first().station.id)
        val sequences = profile.stops.map { it.sequence }
        assertEquals(sequences.sorted(), sequences)
        assertTrue(sequences.size > 10)
    }

    @Test
    fun aStationJustOutsideTheFirstBoxCanBeTheNearest() = runBlocking {
        val near = library.nearestStations(Coordinate(35.216, 139.924), limit = 1).single()
        assertEquals("上総湊駅", near.station.name.japanese)
        assertTrue(near.meters < 5000)
    }

    @Test
    fun nearestStationsAreSortedByDistance() = runBlocking {
        val near = library.nearestStations(Coordinate(34.69, 135.0), limit = 3)
        assertEquals(3, near.size)
        assertEquals("西明石駅", near.first().station.name.japanese)
        assertEquals(near.map { it.meters }.sorted(), near.map { it.meters })
        assertTrue(library.nearestStations(Coordinate(0.0, 0.0), limit = 3).isEmpty())
        assertEquals(Bundled.KYOTO, library.nearestStations(Coordinate(34.9855, 135.7586), limit = 1).first().id)
    }

    @Test
    fun distanceBetweenCoordinatesIsInMeters() {
        val kyoto = Coordinate(34.985556, 135.758611)
        assertEquals(39_670.0, kyoto.meters(Coordinate(34.702485, 135.495951)), 500.0)
        assertEquals(0.0, kyoto.meters(kyoto), 0.0)
    }

    @Test
    fun answersComeFromTheCacheTheSecondTime() = runBlocking {
        StationLibrary(Bundled.file).use { library ->
            assertEquals(0, library.cachedCount)
            val first = library.station(Bundled.KYOTO)
            val count = library.cachedCount
            assertTrue(first === library.station(Bundled.KYOTO))
            assertEquals(count, library.cachedCount)
            library.station("none")
            library.station("none")
            assertEquals(count + 1, library.cachedCount)
        }
    }

    @Test
    fun missingFileFailsToOpen() {
        val error = assertThrows(StationDatabaseException.Open::class.java) {
            StationLibrary(File("/nonexistent/jr-stations.sqlite"))
        }
        assertEquals("Error code: 14", error.message)
    }

    @Test
    fun loadingResultsBecomeStates() = runBlocking {
        assertEquals(Loadable.Loaded(1), Loadable.from { 1 })
        assertEquals(Loadable.Missing, Loadable.from<Int> { null })
        assertEquals(Loadable.Failed, Loadable.from { FailingStore().dataset() })
        assertEquals(2, Loadable.Loaded(2).value)
        assertNull(Loadable.Loading.value)
    }
}

class LibraryCacheTest {
    private fun LibraryCache.put(id: String, value: Int): Int = value(LibraryKey.Station(id)) { value }

    @Test
    fun theLeastRecentlyUsedValueLeavesFirst() {
        val cache = LibraryCache(capacity = 2)
        cache.put("a", 1)
        cache.put("b", 2)
        assertEquals(1, cache.put("a", 9))
        cache.put("c", 3)
        assertTrue(LibraryKey.Station("b") !in cache)
        assertEquals(1, cache.put("a", 9))
        assertEquals(3, cache.put("c", 9))
        assertEquals(2, cache.count)
    }

    @Test
    fun capacityIsAtLeastOne() {
        val cache = LibraryCache(capacity = 0)
        cache.put("a", 1)
        assertEquals(1, cache.capacity)
        assertEquals(1, cache.put("a", 9))
        cache.put("b", 2)
        assertEquals(1, cache.count)
    }
}

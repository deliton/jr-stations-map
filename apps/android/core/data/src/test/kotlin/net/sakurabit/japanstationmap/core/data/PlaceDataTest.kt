package net.sakurabit.japanstationmap.core.data

import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class PlaceDataTest {
    private fun fixture(latest: Boolean = true, check: suspend (StationLibrary) -> Unit) =
        StationLibrary(FixtureDatabase.make(latest)).use { library -> runBlocking { check(library) } }

    @Test
    fun placesNearAStationComeInRankOrder() = fixture { library ->
        val place = library.places("S1").first()
        assertEquals("P1", place.id)
        assertEquals("temple", place.category)
        assertEquals(LocalizedText("東寺", "Tō-ji"), place.name)
        assertEquals(Coordinate(34.980, 135.747), place.coordinate)
        assertEquals(1200, place.meters)
        assertEquals(15, place.walkMinutes)
        assertNull(place.stops)
        assertNull(place.ferryMinutes)
        assertEquals(1, library.dataset().placeCount)
    }

    @Test
    fun nearbyPlacesCarryTheirPhotoAndTheStationToRideTo() = fixture { library ->
        val walk = library.places("S1").first()
        assertNull(walk.via)
        assertEquals("Someone", walk.photo?.author)
        assertEquals(LocalizedText("東寺", "Tō-ji"), walk.photo?.caption)
        assertEquals("https://upload.wikimedia.org/960.jpg", walk.photo?.url)
        val ride = library.places("S2").first()
        assertEquals(2, ride.stops)
        assertEquals(4, ride.walkMinutes)
        assertEquals(LocalizedText("東寺前駅", "Tōjimae Station"), ride.via)
    }

    @Test
    fun kyotoListsItsRidesWithTheStationToRideTo() = runBlocking {
        val nearby = Bundled.library.places(Bundled.KYOTO)
        val tower = nearby.first { it.id == TOWER }
        assertNotNull(tower.photo)
        assertNull(tower.via)
        val inari = nearby.first { it.id == "Q714828" }
        assertEquals(2, inari.stops)
        assertEquals("Inari Station", inari.via?.english)
        assertTrue(nearby.size > 5)
        assertEquals(4, nearby.first().walkMinutes)
        assertEquals("Kyoto Tower", nearby.first().name.english)
    }

    @Test
    fun miyajimaIsAFerryAwayFromItsStation() = runBlocking {
        val shrine = Bundled.library.places("Q875417").first { it.id == "Q191763" }
        assertEquals(10, shrine.ferryMinutes)
        assertNull(shrine.stops)
        assertEquals(listOf(10), Bundled.library.place("Q191763")?.stations?.map { it.ferryMinutes })
    }

    @Test
    fun aPlaceCarriesItsTextPhotosAndStations() {
        for (latest in listOf(true, false)) {
            fixture(latest) { library ->
                val place = checkNotNull(library.place("P1"))
                assertEquals("教王護国寺", place.formalName)
                assertEquals("796", place.founded)
                assertEquals(54.8, place.heightMeters ?: 0.0, 0.0)
                assertEquals("world_heritage", place.heritage)
                assertEquals("A Shingon temple.", place.summary?.english)
                assertEquals("796年に創建。", place.history?.japanese)
                assertEquals("Market on the 21st", place.notes?.english)
                assertEquals(listOf("Someone"), place.photos.map { it.author })
                assertEquals("test", place.dataSource)
                val station = place.stations.single()
                assertEquals("Tōjimae Station", station.station.name.english)
                assertEquals(15, station.walkMinutes)
            }
        }
    }

    @Test
    fun columnsThatOlderDataLacksReadAsMissing() {
        fixture { library ->
            val place = checkNotNull(library.place("P1"))
            assertEquals("Minami-ku, Kyoto", place.city?.english)
            assertEquals("https://toji.or.jp/", place.website)
            val source = place.sources.single()
            assertEquals("東寺", source.title)
            assertEquals("https://ja.wikipedia.org/wiki/%E6%9D%B1%E5%AF%BA", source.url)
            assertEquals("Source: Wikipedia", source.notice.english)
        }
        fixture(latest = false) { library ->
            val place = checkNotNull(library.place("P1"))
            assertNull(place.city)
            assertNull(place.website)
            assertTrue(place.sources.isEmpty())
            assertEquals(1200, library.places("S1").first().meters)
        }
    }

    @Test
    fun placesAreFoundBySearch() = fixture { library ->
        val results = library.search("Tō-ji")
        val hit = results.places.first()
        assertEquals("P1", hit.id)
        assertEquals("京都市南区", hit.city?.japanese)
        assertTrue(results.stations.isEmpty())
    }

    @Test
    fun stationsKeepTheirBuildingYearAndOtherCompanies() = fixture { library ->
        val station = checkNotNull(library.station("S1"))
        assertEquals(1997, station.buildingYear)
        val other = station.otherLines.first()
        assertEquals(LocalizedText("近畿日本鉄道", "Kintetsu"), other.operatorName)
        assertEquals("Kyoto Line", other.lineName.english)
        assertTrue(station.photos.isEmpty())
    }

    @Test
    fun kyotoTowerComesFromTheBundledData() = runBlocking {
        val tower = checkNotNull(Bundled.library.place(TOWER))
        assertEquals("京都タワー", tower.name.japanese)
        assertEquals("wikidata", tower.dataSource)
        assertEquals("Shimogyō-ku, Kyoto", tower.city?.english)
        assertEquals(Bundled.KYOTO, tower.stations.first().id)
        assertEquals(listOf(4, 19, 22), tower.stations.map { it.walkMinutes })
    }

    @Test
    fun onlyWebAddressesBecomeWebsites() {
        assertEquals("https://toji.or.jp/", WebAddress.website("https://toji.or.jp/"))
        assertEquals("HTTP://example.com/a", WebAddress.website("HTTP://example.com/a"))
        assertEquals("http://xn--u9j889ku8iyt8aq4j.com/", WebAddress.website("http://道の駅平泉.com/"))
        assertEquals("https://a.jp/%E6%95%99/b", WebAddress.website("https://a.jp/教/b"))
        for (text in listOf("javascript:alert(1)", "mailto:a@example.com", "not a site", "https://", "")) {
            assertNull(text, WebAddress.website(text))
        }
        assertNull(WebAddress.of(""))
        assertEquals("a%20b", WebAddress.of("a b"))
    }

    private companion object {
        const val TOWER = "Q1201304"
    }
}

class HistoryDataTest {
    private fun history(latest: Boolean, stationId: String): StationHistory =
        StationLibrary(FixtureDatabase.make(latest)).use { runBlocking { it.history(stationId) } }

    @Test
    fun todayAndCuriosityTitlesAreReadWhenTheDataHasThem() {
        val history = history(latest = true, stationId = "S1")
        val story = checkNotNull(history.story)
        assertEquals(LocalizedText("門のそば", "Beside the gate"), story.title)
        assertEquals(LocalizedText("寺に近い。", "寺に近い。"), story.intro)
        assertEquals("Today's building is from 1997.", story.today?.english)
        val highlights = checkNotNull(history.town).highlights
        assertEquals(listOf(null, "A town of merchants"), highlights.map { it.title?.english })
        assertEquals(listOf("S2", "S2"), highlights.map { it.sourceId })
        assertTrue(!history.isEmpty)
    }

    @Test
    fun olderDataWithoutThoseColumnsStillLoads() {
        val history = history(latest = false, stationId = "S1")
        assertEquals("Beside the gate", history.story?.title?.english)
        assertNull(history.story?.today)
        val highlights = checkNotNull(history.town).highlights
        assertTrue(highlights.all { it.title == null })
        assertEquals("南は商人の町だった。", highlights.last().text.english)
    }

    @Test
    fun aStationWithoutAStoryHasNone() {
        val history = history(latest = true, stationId = "S2")
        assertNull(history.story)
        assertTrue(history.isEmpty)
        assertNull(TownFact.of(history.town))
        assertNull(StationStory.of(null, null, null))
    }
}

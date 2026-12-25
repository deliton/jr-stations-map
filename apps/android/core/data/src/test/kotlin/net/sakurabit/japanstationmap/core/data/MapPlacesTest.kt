package net.sakurabit.japanstationmap.core.data

import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class MapPlacesTest {
    private val wide = StationArea(MapRegion(Coordinate(34.9858, 135.7588), 0.14, 0.14))

    private fun places(layer: PinLayer, limit: Int = 120): List<MapPlaceRecord> =
        runBlocking { Bundled.library.mapPlaces(layer, wide, limit) }

    @Test
    fun eachLayerListsItsOwnCategoriesWithLandmarksFirst() {
        val history = places(PinLayer.History)
        val sights = places(PinLayer.Sights)
        assertTrue(history.all { it.kind.layer == PinLayer.History })
        assertTrue(sights.all { it.kind.layer == PinLayer.Sights })
        assertTrue(sights.any { it.id == "Q1201304" })
        val toji = history.first { it.id == "Q1046403" }
        assertTrue(toji.isLandmark)
        assertEquals(16, toji.walkMinutes)
        assertEquals(history.sortedByDescending { it.isLandmark }, history)
        assertEquals(history.take(3), places(PinLayer.History, limit = 3))
    }

    @Test
    fun everyCategoryInTheDataBelongsToTheLayerItsPinShows() {
        for (category in Bundled.ids("SELECT DISTINCT category FROM place")) {
            val layer = if (category in PlaceKind.sightCategories) PinLayer.Sights else PinLayer.History
            assertEquals(category, layer, PlaceKind.of(category).layer)
            assertEquals(category, PlaceKind.of(category).category.name.lowercase())
        }
        assertEquals(PlaceKind(PlaceCategory.Temple, PinLayer.History), PlaceKind.of("other"))
        assertEquals(PlaceCategory.entries.size, PlaceKind.history.size + PlaceKind.sights.size)
        assertEquals(6, PlaceCategory.outings.size)
    }
}

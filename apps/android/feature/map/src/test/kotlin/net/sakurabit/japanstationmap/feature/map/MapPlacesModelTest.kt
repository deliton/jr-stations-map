package net.sakurabit.japanstationmap.feature.map

import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.launch
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest
import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.MapRegion
import net.sakurabit.japanstationmap.core.data.PinLayer
import net.sakurabit.japanstationmap.core.data.PlanePoint
import net.sakurabit.japanstationmap.core.data.StationArea
import net.sakurabit.japanstationmap.core.data.StationLanguage
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import kotlin.time.Duration.Companion.milliseconds

@OptIn(ExperimentalCoroutinesApi::class)
class MapPlacesModelTest {
    private val close = StationArea(MapFixtures.region(0.05))
    private val project = projection(close)

    private suspend fun stations(area: StationArea) =
        MapFixtures.database
            .stations(StationLanguage.Japanese)
            .map { it.place }
            .filter { it in area }

    private suspend fun shown(area: StationArea): MapPlacesModel {
        val model = MapPlacesModel(MapFixtures.library)
        model.load(area)
        model.arrange(PinSurroundings(stations(area)), projection(area))
        return model
    }

    @Test
    fun pinsLeaveEveryStationInViewAtEveryZoom() =
        runTest {
            for (span in listOf(0.05, 0.14, 0.4)) {
                val area = StationArea(MapFixtures.region(span))
                val place = projection(area)
                val pins = shown(area).pins
                val boxes = pins.map { MapPinLayout.box(place(it.coordinate)) }
                assertTrue(stations(area).map(place).none { station -> boxes.any { it.holds(station) } })
                assertTrue(pins.size <= MapPinLayout.LIMIT)
            }
        }

    @Test
    fun zoomingInShowsMorePlacesFromBothLayers() =
        runTest {
            val pins = shown(close).pins
            assertEquals(PinLayer.entries.toSet(), pins.map { it.kind.layer }.toSet())
            assertTrue(pins.size > 5)
        }

    @Test
    fun aLayerTurnedOffTakesItsPinsAndCalloutAway() =
        runTest {
            val model = shown(close)
            val pin = model.pins.first { it.kind.layer == PinLayer.History }
            model.toggle(pin.id, project)
            assertEquals(pin, model.selected)
            assertEquals(project(pin.coordinate), model.calloutTip)
            model.showsHistory = false
            assertEquals(setOf(PinLayer.Sights), model.layers)
            model.arrange(PinSurroundings(), project)
            assertNull(model.selected)
            assertNull(model.calloutTip)
            assertTrue(model.pins.isNotEmpty() && model.pins.all { it.kind.layer == PinLayer.Sights })
            model.showsSights = false
            model.arrange(PinSurroundings(), project)
            assertTrue(model.pins.isEmpty())
        }

    @Test
    fun theChosenPlaceStaysWhileItIsOnTheMap() =
        runTest {
            val model = shown(close)
            val pin = model.pins.last()
            model.toggle(pin.id, project)
            val moved = StationArea(MapRegion(Coordinate(34.9860, 135.7588), 0.05, 0.05))
            model.load(moved)
            model.arrange(PinSurroundings(), projection(moved))
            assertEquals(pin, model.pins.first())
            assertEquals(pin, model.selected)
            val away = StationArea(MapRegion(Coordinate(35.68, 139.76), 0.05, 0.05))
            model.load(away)
            model.arrange(PinSurroundings(), projection(away))
            assertNull(model.selected)
            assertFalse(model.pins.isEmpty())
        }

    @Test
    fun tappingAPinAgainClosesItsCallout() =
        runTest {
            val model = shown(close)
            val pin = model.pins.first()
            model.toggle(pin.id, project)
            model.toggle(pin.id, project)
            assertNull(model.selected)
            assertNull(model.calloutTip)
            model.follow(project)
            assertNull(model.calloutTip)
            model.toggle("missing", project)
            assertNull(model.selected)
        }

    @Test
    fun arrangingKeepsTheCalloutWhereTheMapPutIt() =
        runTest {
            val model = shown(close)
            val tip = PlanePoint(196.0, 400.0)
            model.toggle(model.pins.first().id) { tip }
            model.arrange(PinSurroundings(), project)
            assertEquals(tip, model.calloutTip)
        }

    @Test
    fun withoutAnAreaOrDataThereAreNoPins() =
        runTest {
            val model = shown(close)
            model.load(null)
            model.arrange(PinSurroundings(), project)
            assertTrue(model.pins.isEmpty())
            val failing = MapPlacesModel(null)
            failing.load(close)
            failing.attach(FailingStore())
            failing.attach(null)
            failing.load(close)
            failing.arrange(PinSurroundings(), project)
            assertTrue(failing.pins.isEmpty())
        }

    @Test
    fun onlyTheNewestLoadCounts() =
        runTest {
            val model = MapPlacesModel(SlowStationStore(placesDelay = 300.milliseconds))
            val first = launch { model.load(close) }
            runCurrent()
            model.load(null)
            first.join()
            model.arrange(PinSurroundings(), project)
            assertTrue(model.pins.isEmpty())
        }
}

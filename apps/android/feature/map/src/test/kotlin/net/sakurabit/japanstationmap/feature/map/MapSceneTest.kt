package net.sakurabit.japanstationmap.feature.map

import kotlinx.coroutines.test.runTest
import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.MapRegion
import net.sakurabit.japanstationmap.core.data.PlanePoint
import net.sakurabit.japanstationmap.core.data.PlaneSize
import net.sakurabit.japanstationmap.core.data.StationLanguage
import net.sakurabit.japanstationmap.core.design.MapLayer
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class MapSceneTest {
    private val window = MapWindow(PlaneSize(393.0, 852.0), top = 200.0, bottom = 260.0)
    private val scene =
        MapScene(MapStores(MapFixtures.database, MapFixtures.library), StationLanguage.Japanese, location = null)
            .also { it.window = window }

    private fun sight(span: Double = 0.05) =
        MapSight.showing(MapRegion(MapFixtures.kyotoCentre, span, span), window.open)

    private suspend fun look(sight: MapSight = sight()) {
        scene.follow(sight, null)
        scene.settle(sight)
    }

    @Test
    fun theFocusIsTheMiddleOfTheOpenPartOfTheMap() {
        assertEquals(PlaneSize(393.0, 392.0), window.open)
        assertEquals(PlanePoint(196.5, 396.0), window.focus)
        assertFalse(MapWindow(PlaneSize(393.0, 852.0)).isReady)
    }

    @Test
    fun withoutALocationTheMapStartsAtTheStationInTheMiddle() = runTest {
        look()
        assertEquals(MapFixtures.KYOTO, scene.picker.selection?.detail?.id)
        assertTrue(scene.map.status is MapStatus.Stations || scene.map.status is MapStatus.Part)
        assertTrue(scene.places.pins.isNotEmpty())
    }

    @Test
    fun aPlaceIsDrawnWhereTheCameraPutsIt() = runTest {
        assertNull(scene.project(MapFixtures.kyotoCentre))
        look()
        val middle = checkNotNull(scene.project(MapFixtures.kyotoCentre))
        assertNear(window.focus.x, middle.x)
        assertNear(window.focus.y, middle.y)
        val north = checkNotNull(scene.project(MapFixtures.kyotoCentre.copy(latitude = 35.0)))
        assertTrue(north.y < middle.y)
    }

    @Test
    fun aTiltedMapAsksTheMapWhereAPlaceIs() = runTest {
        scene.follow(sight().copy(pitch = 30.0)) { PlanePoint(1.0, 2.0) }
        assertEquals(PlanePoint(1.0, 2.0), scene.project(MapFixtures.kyotoCentre))
    }

    @Test
    fun aTapFindsTheStationUnderIt() = runTest {
        look()
        val station = scene.marks.stations.first {
            it.id != MapFixtures.KYOTO &&
                touched(it.place) == MapTarget.Station(it.id)
        }
        val target = MapTarget.Station(station.id)
        scene.reach(target)
        assertEquals(station.id, scene.picker.selection?.detail?.id)
        assertEquals(station.id, scene.marks.selected?.id)
    }

    @Test
    fun aTapOnAPinOpensItsCalloutAndASecondOneClosesIt() = runTest {
        look()
        val pin = scene.places.pins.first()
        val tip = shown(pin.coordinate)
        val target = MapTouch.target(scene, PlanePoint(tip.x, tip.y - 25))
        assertEquals(MapTarget.Place(pin.id), target)
        scene.reach(checkNotNull(target))
        assertEquals(pin, scene.places.selected)
        assertEquals(tip, scene.places.calloutTip)
        scene.reach(target)
        assertNull(scene.places.selected)
        assertNull(scene.places.calloutTip)
    }

    @Test
    fun aTapOnTheBareMapReachesNothing() = runTest {
        look()
        assertNull(MapTouch.target(scene, PlanePoint(-500.0, -500.0)))
    }

    @Test
    fun hiddenStationsLeaveOnlyThePlaces() = runTest {
        look()
        assertEquals(MapLayer.entries.toSet(), scene.layers)
        scene.show(MapLayer.Stations, isOn = false)
        assertTrue(scene.marks.stations.isEmpty())
        assertTrue(scene.links.isEmpty())
        assertNull(MapTouch.target(scene, window.focus)?.takeIf { it is MapTarget.Station })
        scene.show(MapLayer.History, isOn = false)
        scene.show(MapLayer.Sights, isOn = false)
        scene.arrange()
        assertTrue(scene.places.pins.isEmpty())
        assertTrue(scene.layers.isEmpty())
    }

    @Test
    fun draggingSelectsNothing() = runTest {
        look()
        val away = sight().copy(center = Coordinate(35.0116, 135.7681))
        look(away)
        assertEquals(MapFixtures.KYOTO, scene.picker.selection?.detail?.id)
        assertEquals(away, scene.sight)
    }

    @Test
    fun theRulerShowsOnlyWhileTheMapIsZooming() {
        scene.follow(sight(), null)
        assertNull(scene.ruler.mark)
        scene.follow(sight().copy(center = MapFixtures.tokyoCentre), null)
        assertNull(scene.ruler.mark)
        scene.follow(sight(0.08).copy(center = MapFixtures.tokyoCentre), null)
        assertNotNull(scene.ruler.mark)
        scene.ruler.hide()
        assertNull(scene.ruler.mark)
    }

    @Test
    fun theRulerPicksARoundDistance() {
        for (span in listOf(0.01, 0.05, 0.3, 2.0, 12.0)) {
            val sight = sight(span)
            val mark = RulerMark.fitting(sight)
            assertTrue(mark.length in RulerMark.LONGEST / 2.6..RulerMark.LONGEST)
            val across = mark.length / sight.scale
            val end = worldPlace(spot(sight.center).let { PlanePoint(it.x + across, it.y) })
            assertEquals(mark.meters, sight.center.meters(end), mark.meters * 0.01)
        }
    }

    private fun touched(place: Coordinate): MapTarget? = MapTouch.target(scene, shown(place))

    private fun shown(place: Coordinate): PlanePoint = checkNotNull(scene.project(place))
}

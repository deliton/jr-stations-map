package net.sakurabit.japanstationmap.feature.places

import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.hypot
import kotlin.math.sin
import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.LocalizedText
import net.sakurabit.japanstationmap.core.data.MapScale
import net.sakurabit.japanstationmap.core.data.PlaceSummary
import net.sakurabit.japanstationmap.core.data.PlaneSize
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class ExploreMapPlanTest {
    private val station = Coordinate(35.0, 135.0)
    private val frame = ExploreMapFrame(width = 393.0, topInset = 59.0)

    private fun place(id: String, east: Double, north: Double, stops: Int? = null) = PlaceSummary(
        id = id,
        category = "temple",
        name = LocalizedText(id, id),
        coordinate = MapScale(station, 1.0).coordinate(PlaneSize(east, -north)),
        meters = 0,
        walkMinutes = 0,
        stops = stops
    )

    private fun plan(vararg places: PlaceSummary) = ExploreMapPlan.of(station, places.toList(), frame)

    private fun shown(plan: ExploreMapPlan) = plan.places.map { it.id }

    @Test
    fun aScaleGoesFromMetresToPointsAndBack() {
        val scale = MapScale(station, 4.0)
        val place = scale.coordinate(PlaneSize(100.0, -50.0))
        assertEquals(hypot(400.0, 200.0), place.meters(station), 3.0)
        val offset = scale.offset(place)
        assertEquals(100.0, offset.width, 0.001)
        assertEquals(-50.0, offset.height, 0.001)
    }

    @Test
    fun theMapPutsTheStationWhereTheDesignHasIt() {
        val plan = plan()
        val spot = plan.point(station)
        assertEquals(frame.station, spot)
        val middle = plan.point(plan.center)
        assertEquals(frame.size.width / 2, middle.x, 0.001)
        assertEquals(frame.size.height / 2, middle.y, 0.001)
        assertEquals(ExploreMapPlan.ALONE, plan.scale.metersPerPoint, 0.0)
    }

    @Test
    fun theZoomIsTheClosestOneThatShowsTheMostPlaces() {
        val near = place("near", east = 300.0, north = -60.0)
        assertEquals(2.0, plan(near).scale.metersPerPoint, 0.0)
        val both = plan(near, place("west", east = -900.0, north = 0.0))
        assertEquals(listOf("near", "west"), shown(both))
        assertTrue(both.scale.metersPerPoint in 5.0..6.0)
    }

    @Test
    fun aStationWhosePlacesAreAllFarZoomsOutToShowOne() {
        val plan = plan(place("far", east = -100.0, north = 1_100.0))
        assertEquals(listOf("far"), shown(plan))
        assertTrue(plan.scale.metersPerPoint in ExploreMapPlan.far)
    }

    @Test
    fun aLongWalkStillFitsOnTheMap() {
        for (step in 0..12) {
            val angle = step * 0.5
            val plan = plan(place("walk", east = cos(angle) * 2_990, north = sin(angle) * 2_990))
            assertEquals("at $angle", listOf("walk"), shown(plan))
        }
    }

    @Test
    fun pinsNeverCoverTheStationTheButtonsOrEachOther() {
        val places = (0 until 40).map { index ->
            val angle = index * 0.7
            place("$index", east = cos(angle) * 60 * index, north = sin(angle) * 40 * index)
        }
        val plan = plan(*places.toTypedArray())
        val boxes = plan.places.map { frame.pin(plan.scale.offset(it.coordinate)) }
        assertEquals(ExploreMapPlan.GOAL, boxes.size)
        boxes.forEachIndexed { index, box ->
            assertTrue(box in frame.pinArea)
            assertFalse((frame.occupied + boxes.take(index)).any(box::intersects))
        }
    }

    @Test
    fun pinsMakeRoomForAButtonThatGrowsWithLargeText() {
        val regular = frame.occupied[1]
        val large = frame.copy(openMapWidth = 190.0).occupied[1]
        assertEquals(ExploreMapFrame.OPEN_MAP_WIDTH, regular.right - regular.left, 0.0)
        assertEquals(190.0, large.right - large.left, 0.0)
        assertEquals(regular.right, large.right, 0.0)
    }

    @Test
    fun placesReachedByTrainStayOffTheMap() {
        assertTrue(plan(place("ride", east = 200.0, north = -100.0, stops = 2)).places.isEmpty())
    }

    @Test
    fun theStillMapAgreesWithThePlanAboutWhereAPlaceIs() {
        val plan = plan(place("near", east = 300.0, north = -60.0))
        val camera = plan.camera()
        val far = plan.scale.coordinate(PlaneSize(150.0, 80.0))
        val drawn = plan.point(far)
        val under = camera.point(far, frame.size)
        assertTrue(abs(drawn.x - under.x) < 0.5 && abs(drawn.y - under.y) < 0.5)
    }
}

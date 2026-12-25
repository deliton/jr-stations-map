package net.sakurabit.japanstationmap.feature.map

import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.MapPlaceRecord
import net.sakurabit.japanstationmap.core.data.PlanePoint
import net.sakurabit.japanstationmap.core.data.PlaneSize
import net.sakurabit.japanstationmap.core.design.CalloutPlacement
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class MapPinLayoutTest {
    private fun record(
        id: String,
        across: Double,
        down: Double = 100.0,
    ) = MapFixtures.place(id, "temple", Coordinate(down, across))

    private val flat = { place: Coordinate -> PlanePoint(place.longitude, place.latitude) }

    private fun MapPinLayout.ids(vararg places: MapPlaceRecord) = fitting(places.toList(), flat).map { it.id }

    @Test
    fun aPinNeverCoversAStationOrItsName() {
        val cases =
            listOf(
                Triple(100, 80, false),
                Triple(100, 100, false),
                Triple(130, 100, false),
                Triple(136, 100, true),
                Triple(100, 114, true),
                Triple(100, 30, false),
                Triple(100, 18, true),
                Triple(150, 45, false),
                Triple(168, 45, true),
            )
        for ((x, y, fits) in cases) {
            val layout = MapPinLayout(listOf(PlanePoint(x.toDouble(), y.toDouble())))
            assertEquals("$x $y", fits, layout.ids(record("a", 100.0)).isNotEmpty())
        }
    }

    @Test
    fun onlyTheSideWithTheNameIsKeptFree() {
        val cases =
            listOf(
                Triple(false, 164, true),
                Triple(true, 164, false),
                Triple(true, 184, true),
                Triple(true, 30, true),
                Triple(false, 30, false),
            )
        for ((isAbove, down, fits) in cases) {
            val layout =
                MapPinLayout(emptyList(), hub = PlanePoint(100.0, down.toDouble()), labelIsAbove = isAbove)
            assertEquals("$isAbove $down", fits, layout.ids(record("a", 100.0)).isNotEmpty())
        }
    }

    @Test
    fun aPinStaysClearOfTheSelectedStation() {
        val cases =
            listOf(
                Triple(150, 100, false),
                Triple(153, 100, true),
                Triple(100, 162, false),
                Triple(100, 164, true),
                Triple(100, 8, false),
                Triple(100, 5, true),
            )
        for ((x, y, fits) in cases) {
            val layout = MapPinLayout(emptyList(), hub = PlanePoint(x.toDouble(), y.toDouble()))
            assertEquals("$x $y", fits, layout.ids(record("a", 100.0)).isNotEmpty())
        }
    }

    @Test
    fun aPinStaysClearOfARaisedName() {
        val layout = MapPinLayout(emptyList(), raisedLabel = PlaneBox(110.0, 60.0, 76.0, 26.0))
        assertEquals(listOf("away"), layout.ids(record("under", 100.0), record("away", 60.0)))
    }

    @Test
    fun placesLeaveOneSideForTheTagOfTheSelectedStation() {
        val sides = listOf(PlaneBox(105.0, 30.0, 76.0, 26.0), PlaneBox(19.0, 30.0, 76.0, 26.0))
        val layout = MapPinLayout(emptyList(), tagSides = sides)
        val right = record("right", 150.0, 60.0)
        val left = record("left", 50.0, 60.0)
        val far = record("far", 260.0, 60.0)
        assertEquals(listOf("right", "far"), layout.ids(right, left, far))
        assertEquals(listOf("left"), layout.ids(left, right))
        assertEquals(listOf("far", "left"), layout.ids(far, left))
    }

    @Test
    fun theFirstPlaceKeepsTheSpotAndCrowdedOnesWait() {
        val places = arrayOf(record("first", 100.0), record("behind", 120.0, 110.0), record("beside", 145.0))
        assertEquals(listOf("first", "beside"), MapPinLayout(emptyList()).ids(*places))
    }

    @Test
    fun aMapNeverShowsMoreThanTheLimit() {
        val places = (0 until 60).map { record("$it", it * 50.0) }.toTypedArray()
        assertEquals((0 until MapPinLayout.LIMIT).map { "$it" }, MapPinLayout(emptyList()).ids(*places))
    }

    @Test
    fun placesOutsideTheProjectionAreSkipped() {
        assertTrue(MapPinLayout(emptyList()).fitting(listOf(record("a", 1.0, 1.0))) { null }.isEmpty())
    }

    @Test
    fun layersTakeTurns() {
        assertEquals(listOf("a", "1", "b", "c"), MapPinLayout.alternating(listOf("a", "b", "c"), listOf("1")))
        assertEquals(listOf("a", "1", "2"), MapPinLayout.alternating(listOf("a"), listOf("1", "2")))
        assertEquals(listOf("1"), MapPinLayout.alternating(emptyList(), listOf("1")))
    }

    @Test
    fun theCalloutStaysOnTheMapAndPointsAtItsPin() {
        val size = PlaneSize(360.0, 500.0)
        val spots =
            mapOf(
                PlanePoint(180.0, 300.0) to CalloutSpot(PlanePoint(180.0, 250.0), 0.0, CalloutPlacement.AbovePin),
                PlanePoint(20.0, 300.0) to CalloutSpot(PlanePoint(130.0, 250.0), -94.0, CalloutPlacement.AbovePin),
                PlanePoint(340.0, 300.0) to CalloutSpot(PlanePoint(230.0, 250.0), 94.0, CalloutPlacement.AbovePin),
                PlanePoint(150.0, 60.0) to CalloutSpot(PlanePoint(150.0, 64.0), 0.0, CalloutPlacement.BelowPin),
            )
        for ((tip, spot) in spots) {
            assertEquals(spot, CalloutSpot.at(tip, size))
        }
        assertNull(CalloutSpot.at(PlanePoint(-4.0, 100.0), size))
    }
}

package net.sakurabit.japanstationmap.feature.map

import kotlinx.coroutines.test.runTest
import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.LocalizedText
import net.sakurabit.japanstationmap.core.data.PlanePoint
import net.sakurabit.japanstationmap.core.data.StationArea
import net.sakurabit.japanstationmap.core.data.StationRecord
import net.sakurabit.japanstationmap.core.design.RailLine
import net.sakurabit.japanstationmap.core.design.TagSide
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Test

class TagLayoutTest {
    private fun place(
        x: Int,
        y: Int,
    ) = Coordinate(-y / 1000.0, x / 1000.0)

    private fun stop(
        id: String,
        x: Int = 0,
    ) = StationRecord(id, id, place(x, 0))

    private fun sides(
        stops: List<StationRecord>,
        hub: String? = null,
        heading: Double = 0.0,
        pins: List<Pair<Int, Int>> = emptyList(),
    ) = TagLayout(360_000.0, heading, hub, 12.0, pins.map { place(it.first, it.second) }).sides(stops)

    @Test
    fun aTagLeavesItsSideToAPlace() {
        val crowds =
            mapOf(
                emptyList<Pair<Int, Int>>() to TagSide.Right,
                listOf(40 to -10) to TagSide.Left,
                listOf(-40 to -10) to TagSide.Right,
                listOf(40 to -40) to TagSide.Right,
                listOf(40 to -10, -40 to -10) to null,
            )
        for ((pins, side) in crowds) {
            assertEquals("$pins", side, sides(listOf(stop("a")), pins = pins)["a"])
        }
    }

    @Test
    fun theSelectedStationHoldsItsTagHigher() {
        val stops = listOf(stop("a"))
        assertEquals(mapOf("a" to TagSide.Left), sides(stops, hub = "a", pins = listOf(40 to -40)))
        assertEquals(mapOf("a" to TagSide.Right), sides(stops, hub = "a", pins = listOf(40 to 0)))
    }

    @Test
    fun aTurnedMapMovesThePlacesAround() {
        val stops = listOf(stop("a"))
        assertEquals(mapOf("a" to TagSide.Right), sides(stops, heading = 180.0, pins = listOf(40 to -10)))
        assertEquals(mapOf("a" to TagSide.Left), sides(stops, heading = 180.0, pins = listOf(-40 to 10)))
    }

    @Test
    fun eastIsUpWhenTheMapFacesEast() {
        val layout = TagLayout(360_000.0, 90.0, null, 12.0, emptyList())
        val away = layout.spot(place(10, 0)) - layout.spot(place(0, 0))
        assertNear(0.0, away.x)
        assertNear(-10.0, away.y)
    }

    @Test
    fun twoTagsNeverOverlap() {
        for ((apart, second) in mapOf(40 to null, 85 to TagSide.Right)) {
            val sides = sides(listOf(stop("a"), stop("b", apart)))
            assertEquals(TagSide.Right, sides["a"])
            assertEquals(second, sides["b"])
        }
    }

    @Test
    fun theTagSitsAgainstTheEdgeOfItsStation() {
        val hub = TagLayout.box(isHub = true, dot = 23.0, side = TagSide.Right).moved(PlanePoint(0.0, HubBox.LIFT))
        assertNear(5.0, hub.left)
        assertNear(-14.0, hub.bottom)
        val dot = TagLayout.box(isHub = false, dot = 27.0, side = TagSide.Right)
        assertNear(2.5, dot.left)
        assertNear(-7.0, dot.bottom)
        val left = TagLayout.box(isHub = true, dot = 23.0, side = TagSide.Left)
        assertNear(-5.0, left.right)
    }

    @Test
    fun theSightsAroundKyotoKeepTheirPinsAndNoTagCoversThem() =
        runTest {
            for (span in listOf(0.14, 0.07, 0.056, 0.045)) checkSights(span)
        }

    private suspend fun checkSights(span: Double) {
        val area = StationArea(MapFixtures.region(span))
        val project = projection(area)
        val shinkansen = RailLine.of(LocalizedText("東海道新幹線", "Tōkaidō Shinkansen"), hex = null, isShinkansen = true)
        val kyoto = MapFixtures.hub(lines = listOf(shinkansen))
        val map = MapFixtures.model()
        map.show(MapFixtures.region(span))
        val places = MapPlacesModel(MapFixtures.library)
        places.showsHistory = false
        places.load(area)
        val space = map.marks(setOf(kyoto.id), kyoto).hubSpace
        places.arrange(PinSurroundings(hub = kyoto.coordinate, space = space), project)
        assertFalse(places.pins.isEmpty())
        assertEquals("$span", span < 0.06, places.pins.any { it.name.japanese == "京都国立博物館" })
        val marks = map.marks(setOf(kyoto.id), kyoto, places.pins)
        assertNotNull(marks.tagged[kyoto.id])
        val heads = places.pins.map { MapMarks.PIN_HEAD.moved(project(it.coordinate)) }
        for (tag in marks.tags.mapNotNull { it.placed(project) }) {
            assertTrue(heads.none(tag.inset(1.0)::meets))
        }
    }
}

fun projection(
    area: StationArea,
    width: Double = 393.0,
): (Coordinate) -> PlanePoint {
    val scale = width / (area.east - area.west)
    return { PlanePoint((it.longitude - area.west) * scale, (area.north - it.latitude) * scale * 1.22) }
}

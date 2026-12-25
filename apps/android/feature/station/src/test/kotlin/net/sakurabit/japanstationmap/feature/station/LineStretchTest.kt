package net.sakurabit.japanstationmap.feature.station

import net.sakurabit.japanstationmap.core.data.LineProfile
import net.sakurabit.japanstationmap.core.data.LineStop
import net.sakurabit.japanstationmap.core.data.StationSample
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import kotlin.math.abs

class LineStretchTest {
    private val stops = listOf("yamashina", "kyoto", "nishioji", "katsuragawa").mapIndexed { index, id ->
        LineStop(station = StationSample.summary(id, id, id), sequence = index + 1, code = null)
    }

    private fun stretch(id: String, stops: List<LineStop> = this.stops, isLoop: Boolean = false): LineStretch =
        checkNotNull(LineStretch.of(stops, id, isLoop))

    private fun shown(stretch: LineStretch): List<String?> =
        (stretch.center - 1..stretch.center + 1).map { stretch.stop(it)?.station?.id }

    private fun ids(stretch: LineStretch): List<String> = stretch.stops.map { it.station.id }

    private fun side(ids: List<String>, from: Int, branch: String, junction: String, end: String?): List<LineStop> =
        ids.mapIndexed { index, id ->
            LineStop(
                station = StationSample.summary(id, id, id),
                sequence = from + index,
                code = null,
                branch = branch,
                junction = junction,
                rejoins = end,
            )
        }

    @Test
    fun aStationNotOnTheLineHasNoStretch() {
        assertNull(LineStretch.of(stops, "nara"))
    }

    @Test
    fun theStretchOpensOnTheStationWithItsNeighbours() {
        val stretch = stretch("kyoto")
        assertEquals(listOf("yamashina", "kyoto", "nishioji"), shown(stretch))
        assertEquals(StretchRole.entries, (0..2).map { stretch.cell(it).role })
        assertEquals(listOf(true, true, true, false), (0..3).map { stretch.cell(it).isVisible })
        assertEquals(listOf(false, true, false), (0..2).map(stretch::isHere))
        assertEquals(listOf(-1, 0, 1, 2, 3, 4), stretch.window)
        assertEquals(2, stretch.position)
        assertTrue(stretch.isCentered)
        assertFalse(stretch.atStart)
        assertFalse(stretch.atEnd)
    }

    @Test
    fun theFirstStationHasAnEmptySlotBeforeIt() {
        val stretch = stretch("yamashina")
        val before = stretch.cell(-1)
        assertNull(before.stop)
        assertFalse(before.hasLineBefore)
        assertFalse(before.hasLineAfter)
        assertFalse(stretch.cell(0).hasLineBefore)
        assertTrue(stretch.cell(0).hasLineAfter)
        assertFalse(stretch.canOpen(-1))
        assertTrue(stretch.atStart)
    }

    @Test
    fun theInformationChangesOnlyWhenTheDotArrives() {
        val moving = stretch("kyoto").depart(2)
        assertTrue(moving.isMoving)
        assertEquals(2, moving.focus)
        assertEquals(1, moving.center)
        assertEquals(2, moving.position)
        assertTrue(moving.cell(1).isSelected)
        val arrived = moving.arrive()
        assertEquals(3, arrived.position)
        assertTrue(arrived.cell(2).isSelected)
        assertEquals(1, arrived.center)
        val settled = arrived.settle()
        assertTrue(settled.isCentered)
        assertEquals(listOf("kyoto", "nishioji", "katsuragawa"), shown(settled))
    }

    @Test
    fun quickStepsKeepTheDotOneStopFromTheMiddleAndStopAtTheEnds() {
        var stretch = stretch("yamashina")
        repeat(6) {
            stretch = stretch.depart(stretch.focus + 1)
            assertEquals(1, abs(stretch.focus - stretch.center))
        }
        assertEquals(3, stretch.focus)
        assertEquals(3, stretch.moves)
        assertTrue(stretch.atEnd)
        stretch = stretch.settle()
        assertEquals(listOf("nishioji", "katsuragawa", null), shown(stretch))
        assertFalse(stretch.cell(3).hasLineAfter)
        stretch = stretch.returnHere()
        assertEquals(0, stretch.focus)
        assertTrue(stretch.isCentered)
    }

    @Test
    fun onlyAnEmptyDotOpensAndNothingMovesWhileLeaving() {
        val stretch = stretch("kyoto")
        assertEquals(listOf(true, false, true, true), (0..3).map(stretch::canOpen))
        val leaving = stretch.depart(0, leaving = true)
        assertTrue((0..3).none(leaving::canMove))
        assertEquals(0, leaving.depart(2).focus)
        val landed = leaving.landed()
        assertEquals(0, landed.here)
        assertEquals(1, landed.center)
        assertEquals(1, landed.position)
        assertTrue(landed.canMove(1))
    }

    @Test
    fun aLoopHasNoEnds() {
        val stretch = stretch("yamashina", isLoop = true)
        assertEquals(listOf("katsuragawa", "yamashina", "kyoto"), shown(stretch))
        assertFalse(stretch.atStart)
        assertEquals(9, stretch.window.size)
        val back = stretch.depart(-1).settle()
        assertEquals(4, back.position)
        assertEquals(3, back.landed().here)
        assertTrue(back.isHere(4))
        assertFalse(back.atEnd)
    }

    @Test
    fun aBranchStationFollowsTheMainLineToItsJunction() {
        val branch = listOf("fushimi", "uji").mapIndexed { index, id ->
            LineStop(StationSample.summary(id, id, id), sequence = index + 5, code = null, branch = "kyoto")
        }
        val part = LineStop(StationSample.summary("uno", "uno", "uno"), sequence = 9, code = null, branch = "part-2")
        val all = stops + branch + part
        val main = stretch("katsuragawa", all)
        assertEquals(listOf("yamashina", "kyoto", "nishioji", "katsuragawa"), ids(main))
        assertTrue(main.atEnd)
        assertFalse(main.isOnBranch)
        val side = stretch("fushimi", all)
        assertEquals(listOf("yamashina", "kyoto", "fushimi", "uji"), ids(side))
        assertTrue(side.isOnBranch)
        val apart = stretch("uno", all)
        assertEquals(listOf("uno"), ids(apart))
        assertFalse(apart.isOnBranch)
        val item = StationLineItem.of(LineProfile(line = StationSample.kyotoLine, stops = all), "fushimi")
        assertEquals("uji", item?.directions?.end?.english)
    }

    @Test
    fun aTrackThatComesBackGoesOnAlongTheMainLine() {
        val track = side(listOf("tofukuji", "inari"), 5, "kyoto", "kyoto", "katsuragawa")
        val stretch = stretch("inari", stops + track)
        assertEquals(listOf("yamashina", "kyoto", "tofukuji", "inari", "katsuragawa"), ids(stretch))
        assertFalse(stretch.isOnBranch)
    }

    @Test
    fun twoBranchesOfOneStationAndABranchOfABranchKeepTheirOwnWay() {
        val all = stops + side(listOf("fushimi", "uji"), 5, "kyoto", "kyoto", null) +
            side(listOf("saiin"), 7, "kyoto-2", "kyoto", null) +
            side(listOf("nara"), 8, "fushimi", "fushimi", null)
        assertEquals(listOf("yamashina", "kyoto", "saiin"), ids(stretch("saiin", all)))
        val deep = stretch("nara", all)
        assertEquals(listOf("yamashina", "kyoto", "fushimi", "nara"), ids(deep))
        assertTrue(deep.isOnBranch)
    }

    @Test
    fun stopNamesDropTheStationWord() {
        assertEquals("Yamashina", StopName.short("Yamashina Station"))
        assertEquals("山科", StopName.short("山科駅"))
        assertEquals("駅", StopName.short("駅"))
        assertEquals("Station", StopName.short("Station"))
        assertEquals("Kyōto", StopName.short(StationSample.kyotoSummary.name).english)
    }

    @Test
    fun aLineShowsOnlyTheDirectionsYouCanTravelFromHere() {
        val (kyoto, nara) = StationPreview.lines
        assertEquals("Maibara", kyoto.directions.start?.english)
        assertEquals("Ōsaka", kyoto.directions.end?.english)
        assertNull(nara.directions.start)
        assertEquals("Nara", nara.directions.end?.english)
        assertNotNull(kyoto.colorHex)
    }

    @Test
    fun aLineThatDoesNotStopHereIsLeftOut() {
        assertNull(StationLineItem.of(LineProfile(line = StationSample.naraLine, stops = emptyList()), "x"))
    }
}

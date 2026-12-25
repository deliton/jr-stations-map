package net.sakurabit.japanstationmap.feature.map

import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.LaneMark
import net.sakurabit.japanstationmap.core.data.LinePath
import net.sakurabit.japanstationmap.core.data.PlanePoint
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.round

class LaneSpreadTest {
    private fun track(vararg metres: Pair<Int, Int>) =
        metres.map { (east, north) -> Coordinate(north / METERS_PER_DEGREE, east / METERS_PER_DEGREE) }

    private fun metres(track: List<Coordinate>) =
        track.map { PlanePoint(it.longitude, it.latitude) * METERS_PER_DEGREE }

    private fun moved(
        spacing: Double,
        track: List<Coordinate>,
        vararg lanes: LaneMark,
    ) = metres(LaneSpread(spacing).apply(track, lanes.toList()))

    @Test
    fun aPositiveLaneRunsOnTheRightOfTheTrack() {
        val moved = moved(10.0, track(0 to 0, 1000 to 0), LaneMark(0, 0.5))
        assertEquals(2, moved.size)
        moved.forEach { assertNear(-5.0, it.y) }
    }

    @Test
    fun theDistanceToTheTrackHoldsAroundABend() {
        val moved = moved(20.0, track(0 to 0, 500 to 0, 500 to 500), LaneMark(0, -1.0))
        assertEquals(3, moved.size)
        assertNear(480.0, moved[1].x, 0.1)
        assertNear(20.0, moved[1].y, 0.1)
    }

    @Test
    fun aLaneChangeIsSpreadOverADistanceAndEndsWhereItShould() {
        val moved = moved(10.0, track(0 to 0, 1000 to 0, 2000 to 0), LaneMark(0, 0.0), LaneMark(1, 1.0))
        assertEquals(listOf(0.0, 900.0, 1000.0, 1100.0, 2000.0), moved.map { round(it.x) })
        assertEquals(listOf(0.0, 0.0, -5.0, -10.0, -10.0), moved.map { round(it.y * 10) / 10 + 0.0 })
    }

    @Test
    fun aShortStretchKeepsItsLaneInTheMiddle() {
        val moved =
            moved(
                10.0,
                track(0 to 0, 1000 to 0, 1100 to 0, 2000 to 0),
                LaneMark(0, 0.0),
                LaneMark(1, 1.0),
                LaneMark(2, 0.0),
            )
        assertTrue(moved.any { abs(it.x - 1050) < 1 && abs(it.y + 10) < 0.1 })
    }

    @Test
    fun aTrackWithoutLanesOrWithOnePointStays() {
        val track = track(0 to 0, 1000 to 0)
        assertEquals(track, LaneSpread(10.0).apply(track, emptyList()))
        assertEquals(track.take(1), LaneSpread(10.0).apply(track.take(1), listOf(LaneMark(0, 1.0))))
        val line = ShadedLine(LinePath("a", "a", null, track), emptyList())
        assertEquals("a", line.spread(LaneSpread(10.0)).id)
    }

    @Test
    fun linesOnOneTrackAreDrawnApart() {
        val track = track(0 to 0, 1000 to 0)
        val drawn =
            listOf(-0.5, 0.5).map { lane ->
                ShadedLine(LinePath("$lane", "a", null, track, listOf(LaneMark(0, lane))), emptyList())
                    .spread(LaneSpread(10.0))
            }
        assertTrue(drawn.none { it.id == "-0.5" || it.id == "0.5" })
        metres(drawn[0].path.coordinates).forEach { assertNear(5.0, it.y) }
        metres(drawn[1].path.coordinates).forEach { assertNear(-5.0, it.y) }
    }

    @Test
    fun spacingHoldsUntilTheZoomHasReallyChanged() {
        val first = LaneSpread(0.0).following(7_000_000.0, 35.0)
        assertEquals(LaneSpread.at(7_000_000.0, 35.0), first)
        assertEquals(first, first.following(6_900_000.0, 35.0))
        assertEquals(LaneSpread.at(2_300_000.0, 35.0), first.following(2_300_000.0, 35.0))
        assertEquals(first, first.following(0.0, 35.0))
        assertEquals(first, first.following(Double.POSITIVE_INFINITY, 35.0))
    }

    @Test
    fun aRepeatedPointDoesNotBreakTheLine() {
        val moved = moved(10.0, track(0 to 0, 500 to 0, 500 to 0, 1000 to 0), LaneMark(0, 1.0))
        moved.forEach { assertNear(-10.0, it.y) }
    }

    @Test
    fun spacingIsOneLineWidthOnScreenAndMovesInSteps() {
        val latitude = MapFixtures.kyotoCentre.latitude
        for (span in listOf(0.005, 0.02, 0.026, 0.1)) {
            val onScreen = span * METERS_PER_DEGREE * cos(latitude * PI / 180) / 400
            val scale = 400 * 360 / span
            val share = LaneSpread.at(scale, latitude).spacing / (onScreen * LineWeight.at(scale, latitude).lane)
            assertTrue("$span $share", share > 0.91 && share < 1.1)
        }
        assertEquals(LaneSpread.at(400 * 360 / 0.02, latitude), LaneSpread.at(400 * 360 / 0.0205, latitude))
    }
}

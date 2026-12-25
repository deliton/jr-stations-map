package net.sakurabit.japanstationmap.core.data

import kotlin.math.abs
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class TraceGeometryTest {
    private val straight = listOf(Grid.at(0.0), Grid.at(1_000.0), Grid.at(2_000.0))
    private val far = listOf(Grid.at(5_000.0), Grid.at(6_000.0))
    private val loop = listOf(
        Grid.at(0.0),
        Grid.at(2_000.0),
        Grid.at(2_000.0, 2_000.0),
        Grid.at(0.0, 2_000.0),
        Grid.at(0.0)
    )

    @Test
    fun encodedPiecesWithOnePointAreDropped() {
        val pieces = TraceGeometry.pieces(listOf("_p~iF~ps|U_ulLnnqC_mqNvxq`@", "_p~iF~ps|U"))
        assertEquals(listOf(3), pieces.map { it.size })
        assertEquals(
            listOf(Coordinate(38.5, -120.2), Coordinate(40.7, -120.95), Coordinate(43.252, -126.453)),
            pieces[0]
        )
    }

    @Test
    fun aNumberCutShortIsDropped() {
        assertEquals(emptyList<Coordinate>(), EncodedPolyline.decode(""))
        assertEquals(listOf(Coordinate(38.5, -120.2)), EncodedPolyline.decode("_p~iF~ps|U_ulLnnq"))
    }

    @Test
    fun aPointProjectsOntoTheNearestSegment() {
        val hit = TraceGeometry.project(Grid.at(1_500.0, 100.0), straight)
        assertEquals(1, hit.segment)
        assertEquals(0.5, hit.fraction, 0.001)
        assertEquals(100.0, hit.distance, 0.5)
        assertTrue(Grid.close(TraceGeometry.point(straight, hit), Grid.at(1_500.0)))
    }

    @Test
    fun aRepeatedPointCountsAsTheStartOfItsSegment() {
        val hit = TraceGeometry.project(Grid.at(0.0, 50.0), listOf(Grid.at(0.0), Grid.at(0.0)))
        assertEquals(0.0, hit.fraction, 0.0)
        assertEquals(50.0, hit.distance, 0.5)
    }

    @Test
    fun aTrackThatPassesTwiceGivesTwoHits() {
        val outAndBack = listOf(Grid.at(0.0), Grid.at(3_000.0), Grid.at(3_000.0, 100.0), Grid.at(0.0, 100.0))
        assertEquals(listOf(0, 2), TraceGeometry.hits(Grid.at(1_000.0, 50.0), outAndBack).map { it.segment })
        assertTrue(TraceGeometry.hits(Grid.at(1_000.0, 900.0), outAndBack).isEmpty())
    }

    @Test
    fun aSliceRunsEitherWay() {
        val start = TraceGeometry.project(Grid.at(500.0), straight)
        val end = TraceGeometry.project(Grid.at(1_500.0), straight)
        val forward = TraceGeometry.slice(straight, start, end)
        assertEquals(3, forward.size)
        assertTrue(Grid.close(forward.first(), Grid.at(500.0)) && Grid.close(forward.last(), Grid.at(1_500.0)))
        assertEquals(forward.reversed(), TraceGeometry.slice(straight, end, start))
        assertEquals(1_000.0, TraceGeometry.length(forward), 1.0)
    }

    @Test
    fun anOpenTrackHasOneRouteAndALoopHasTwo() {
        val start = TraceGeometry.project(Grid.at(100.0), loop)
        val end = TraceGeometry.project(Grid.at(0.0, 100.0), loop)
        assertEquals(1, TraceGeometry.routes(straight, start, start).size)
        val lengths = TraceGeometry.routes(loop, start, end).map(TraceGeometry::length)
        assertEquals(2, lengths.size)
        assertTrue(lengths[0] > 7_000)
        assertTrue(lengths[1] < 300)
        assertTrue(TraceGeometry.length(TraceGeometry.routes(loop, end, start)[1]) < 300)
    }

    @Test
    fun aSpanTakesTheShortWayRoundALoop() {
        val path = checkNotNull(TraceGeometry.span(Grid.at(500.0), Grid.at(0.0, 500.0), listOf(loop)))
        assertEquals(1_000.0, TraceGeometry.length(path), 1.0)
        assertTrue(Grid.close(path.first(), Grid.at(500.0)) && Grid.close(path.last(), Grid.at(0.0, 500.0)))
    }

    @Test
    fun aSpanNeedsBothStationsNearTheSamePiece() {
        assertNull(TraceGeometry.span(Grid.at(100.0), Grid.at(5_500.0), listOf(straight, far)))
        assertNull(TraceGeometry.span(Grid.at(100.0), Grid.at(100.0, 900.0), listOf(straight)))
    }

    @Test
    fun theNearestPieceMustBeWithinReach() {
        assertNull(TraceGeometry.nearest(Grid.at(100.0, 900.0), listOf(straight)))
        val anchor = checkNotNull(TraceGeometry.nearest(Grid.at(100.0, 10.0), listOf(far, straight)))
        assertEquals(straight, anchor.piece)
        assertEquals(0, anchor.hit.segment)
    }

    @Test
    fun theTipFacingTheTargetIsChosen() {
        assertEquals(TraceGeometry.head, TraceGeometry.tip(straight, Grid.at(-500.0)))
        assertEquals(1, TraceGeometry.tip(straight, Grid.at(2_500.0)).segment)
    }

    @Test
    fun aGapBetweenPiecesIsBridgedAtTheirEnds() {
        val pieces = listOf(listOf(Grid.at(0.0), Grid.at(1_000.0)), listOf(Grid.at(1_500.0), Grid.at(3_000.0)))
        val path = checkNotNull(TraceGeometry.bridge(Grid.at(100.0), Grid.at(2_900.0), pieces))
        assertTrue(Grid.close(path.first(), Grid.at(100.0)) && Grid.close(path.last(), Grid.at(2_900.0)))
        assertEquals(2_800.0, TraceGeometry.length(path), 1.0)
    }

    @Test
    fun aBranchIsBridgedWhereItLeavesTheMainTrack() {
        val main = listOf(Grid.at(0.0), Grid.at(3_000.0))
        val branch = listOf(Grid.at(1_500.0, 100.0), Grid.at(1_500.0, 3_000.0))
        val end = Grid.at(1_500.0, 2_900.0)
        val path = checkNotNull(TraceGeometry.bridge(Grid.at(100.0), end, listOf(main, branch)))
        assertTrue(path.any { Grid.close(it, Grid.at(1_500.0)) })
        assertEquals(4_300.0, TraceGeometry.length(path), 2.0)
        val back = checkNotNull(TraceGeometry.bridge(end, Grid.at(100.0), listOf(branch, main)))
        assertEquals(4_300.0, TraceGeometry.length(back), 2.0)
    }

    @Test
    fun nothingNearMeansNoBridge() {
        assertNull(TraceGeometry.bridge(Grid.at(100.0, 900.0), Grid.at(1_900.0), listOf(straight)))
        assertNull(TraceGeometry.bridge(Grid.at(100.0), Grid.at(1_900.0, 900.0), listOf(straight)))
    }

    @Test
    fun aTrackThatRunsPastTheStationAndBackIsCut() {
        val path = listOf(
            Grid.at(0.0),
            Grid.at(1_000.0),
            Grid.at(1_400.0, 5.0),
            Grid.at(900.0, 10.0),
            Grid.at(900.0, 2_000.0)
        )
        val clean = TraceSpikes.removed(path)
        assertEquals(listOf(path[0], path[3], path[4]), clean)
        assertTrue(TraceGeometry.length(clean) < TraceGeometry.length(path) - 700)
    }

    @Test
    fun bendsAndRepeatedEndsAreKept() {
        val bend = listOf(Grid.at(0.0), Grid.at(1_000.0), Grid.at(1_000.0, 1_000.0), Grid.at(0.0, 1_000.0))
        assertEquals(bend, TraceSpikes.removed(bend))
        val repeated = listOf(Grid.at(0.0), Grid.at(0.0), Grid.at(500.0))
        assertEquals(repeated.drop(1), TraceSpikes.removed(repeated))
        assertTrue(TraceSpikes.removed(emptyList()).isEmpty())
    }

    @Test
    fun aLongWayBackIsNotASpike() {
        val turn = listOf(Grid.at(0.0), Grid.at(9_000.0), Grid.at(2_000.0, 100.0))
        assertEquals(turn, TraceSpikes.removed(turn))
    }

    @Test
    fun theFrameGrowsForTallLinesWithinItsLimits() {
        val wide = TraceArea(south = 35.0, north = 35.1, west = 135.0, east = 137.0)
        val tall = TraceArea(south = 34.0, north = 36.0, west = 135.0, east = 135.1)
        assertEquals(PlaneSize(361.0, 170.0), TraceFrame(wide, width = 361.0).size)
        assertEquals(PlaneSize(361.0, 280.0), TraceFrame(tall, width = 361.0).size)
        val even = TraceFrame(TraceArea(south = 35.0, north = 35.5, west = 135.0, east = 136.0), width = 361.0)
        assertTrue(even.size.height in TraceFrame.heights)
        val top = even.point(Coordinate(35.5, 135.0))
        assertTrue(abs(top.x - TraceFrame.INSET) < 0.001 && abs(top.y - TraceFrame.INSET) < 0.001)
    }

    @Test
    fun aTallLineFillsTheHeightAndItsViewReachesTheEdges() {
        val tall = TraceArea(south = 34.0, north = 36.0, west = 135.0, east = 135.1)
        val frame = TraceFrame(tall, width = 361.0)
        val south = frame.point(Coordinate(34.0, 135.05))
        assertEquals(180.5, south.x, 0.001)
        assertEquals(frame.size.height - TraceFrame.INSET, south.y, 0.001)
        val corner = frame.point(Coordinate(frame.visible.north, frame.visible.west))
        assertTrue(abs(corner.x) < 0.001 && abs(corner.y) < 0.001)
        assertTrue(frame.visible.meets(tall))
        assertTrue(!frame.visible.meets(TraceArea(south = 34.0, north = 36.0, west = 150.0, east = 151.0)))
        assertTrue(frame.visible.grown(0.5).west < frame.visible.west)
    }

    @Test
    fun aSinglePointSitsInTheMiddle() {
        val point = Coordinate(35.0, 135.0)
        val area = TraceArea.of(listOf(point))
        assertNotNull(area)
        val frame = TraceFrame(checkNotNull(area), width = 100.0)
        val placed = frame.point(point)
        assertEquals(50.0, placed.x, 0.001)
        assertEquals(frame.size.height / 2, placed.y, 0.001)
        assertNull(TraceArea.of(emptyList()))
    }

    @Test
    fun aScaleTurnsPointsIntoCoordinatesAndBack() {
        val scale = MapScale(Coordinate(35.0, 135.0), metersPerPoint = 10.0)
        val offset = scale.offset(Coordinate(35.0 - 0.01, 135.0 + 0.01))
        assertEquals(111.32, offset.height, 1e-6)
        assertEquals(91.188, offset.width, 1e-3)
        val back = scale.coordinate(offset)
        assertEquals(34.99, back.latitude, 1e-9)
        assertEquals(135.01, back.longitude, 1e-9)
    }
}

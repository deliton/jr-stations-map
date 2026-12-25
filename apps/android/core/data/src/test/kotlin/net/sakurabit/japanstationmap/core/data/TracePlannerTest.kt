package net.sakurabit.japanstationmap.core.data

import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.sin
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test

class TracePlannerTest {
    private val track = listOf(Grid.at(0.0), Grid.at(3_000.0))
    private val start = Grid.station("A", 100.0, 50.0)
    private val middle = Grid.station("B", 1_500.0, 50.0)
    private val end = Grid.station("C", 2_900.0, 50.0)
    private val junction = Grid.station("J", 0.0)
    private val none: Borrow = { _, _ -> emptyList() }

    @Test
    fun ownTrackComesFirstAndNothingIsBorrowed() {
        var asked = 0
        val leg = TracePlanner.leg(start, end, listOf(track)) { _, _ ->
            asked += 1
            emptyList()
        }
        assertEquals(TraceLegKind.Own, leg.kind)
        assertEquals(0, asked)
        assertTrue(Grid.close(leg.points.first(), Grid.at(100.0)) && Grid.close(leg.points.last(), Grid.at(2_900.0)))
    }

    @Test
    fun trackFromAnotherLineIsBorrowedWhenTheLineHasNone() {
        var asked = emptyList<String>()
        val leg = TracePlanner.leg(start, end, emptyList()) { first, second ->
            asked = listOf(first.id, second.id)
            listOf(track)
        }
        assertEquals(TraceLegKind.Borrowed, leg.kind)
        assertEquals(listOf("A", "C"), asked)
    }

    @Test
    fun aGapInTheLinesOwnTrackIsBridged() {
        val pieces = listOf(listOf(Grid.at(0.0), Grid.at(1_000.0)), listOf(Grid.at(1_500.0), Grid.at(3_000.0)))
        val leg = TracePlanner.leg(start, end, pieces, none)
        assertEquals(TraceLegKind.Bridged, leg.kind)
        assertTrue(Grid.close(leg.points.last(), Grid.at(2_900.0)))
    }

    @Test
    fun withNoTrackTheStationsAreJoinedStraight() {
        val leg = TracePlanner.leg(start, end, emptyList(), none)
        assertEquals(TraceLeg(TraceLegKind.Straight, listOf(start.coordinate, end.coordinate)), leg)
    }

    @Test
    fun aFailedLookupOfOtherLinesIsReported() {
        assertThrows(StationDatabaseException::class.java) {
            TracePlanner.leg(start, end, emptyList()) { _, _ -> throw StationDatabaseException.Query("x") }
        }
    }

    @Test
    fun theDotsAreWhereTheLegsMeetTheTrack() {
        val run = TracePlanner.run(listOf(start, middle, end), listOf(track), borrow = none)
        assertEquals(2, run.legs.size)
        assertEquals(3, run.dots.size)
        assertEquals(run.dots.first(), run.points.first())
        assertEquals(run.dots.last(), run.points.last())
        val expected = listOf(Grid.at(100.0), Grid.at(1_500.0), Grid.at(2_900.0))
        assertTrue(run.dots.zip(expected).all { (dot, place) -> Grid.close(dot, place) })
    }

    @Test
    fun aSingleStationIsADotAndNoStationsIsNothing() {
        val single = TracePlanner.run(listOf(start), listOf(track), borrow = none)
        assertEquals(TraceRun(listOf(start), emptyList()), single)
        assertEquals(listOf(start.coordinate), single.dots)
        assertTrue(TracePlanner.run(emptyList(), listOf(track), borrow = none).dots.isEmpty())
    }

    @Test
    fun aBranchRunStartsAtItsJunction() {
        val runs = TracePlanner.stationRuns(LineSample.suigun).flatten()
        assertEquals(listOf(6, 6), runs.map { it.size })
        assertEquals(LineSampleStops.JUNCTION, runs[1].first().id)
        assertEquals(LineSampleStops.suigunMain.first().station.id, runs[0].first().id)
    }

    private fun ids(stations: List<StationSummary>, reach: Double): List<List<String>> =
        TracePlanner.chains(stations, reach).map { chain -> chain.map { it.id } }

    @Test
    fun stationsInOrderStayInOneChain() {
        val line = listOf(
            junction,
            Grid.station("A", 1_000.0),
            Grid.station("B", 2_000.0),
            Grid.station("C", 2_500.0),
        )
        assertEquals(listOf(listOf("J", "A", "B", "C")), ids(line, 1.0))
        assertTrue(ids(emptyList(), 1.0).isEmpty())
        assertEquals(listOf(listOf("J")), ids(listOf(junction), 1.0))
    }

    @Test
    fun twoSpursFromOneJunctionBecomeTwoChains() {
        val spurs = listOf(
            junction,
            Grid.station("A", -3_000.0),
            Grid.station("B", 2_000.0),
            Grid.station("C", 3_000.0),
        )
        assertEquals(listOf(listOf("J", "A"), listOf("J", "B", "C")), ids(spurs, 1.0))
    }

    @Test
    fun aMainLineBreaksOnlyWhenAnotherStationIsMuchCloser() {
        val bend = listOf(junction, Grid.station("A", 3_000.0), Grid.station("B", 1_100.0))
        assertEquals(listOf(listOf("J", "A"), listOf("J", "B")), ids(bend, TracePlanner.BRANCH_REACH))
        assertEquals(listOf(listOf("J", "A", "B")), ids(bend, TracePlanner.MAIN_REACH))
        val back = listOf(junction, Grid.station("A", 17_000.0), Grid.station("B", 4_000.0))
        assertEquals(listOf(listOf("J", "A"), listOf("J", "B")), ids(back, TracePlanner.MAIN_REACH))
    }

    @Test
    fun aRingOfStationsIsClosed() {
        val ring = List(10) { index ->
            val angle = index / 9.5 * 2 * PI
            Grid.station("$index", cos(angle) * 5_000, sin(angle) * 5_000)
        }
        val run = TracePlanner.run(ring, emptyList(), borrow = none)
        assertEquals(listOf(ring[9].coordinate, ring[0].coordinate), run.closing?.points)
        assertEquals(run.points.first(), run.points.last())
        assertEquals(listOf("0"), LineTrace(listOf(run)).ends.map { it.station.id })
        assertNull(TracePlanner.run(ring.take(8), emptyList(), borrow = none).closing)
        assertNull(TracePlanner.run(ring, emptyList(), canClose = false, borrow = none).closing)
        assertNull(TracePlanner.run(ring.take(3), emptyList(), borrow = none).closing)
    }

    @Test
    fun ownAndBorrowedTrackAreJoinedWhenTheWayIsShort() {
        val first = Grid.station("A", 0.0)
        val last = Grid.station("B", 4_000.0)
        val joined = TracePlanner.leg(first, last, listOf(listOf(Grid.at(0.0), Grid.at(1_900.0)))) { _, _ ->
            listOf(listOf(Grid.at(2_000.0), Grid.at(4_000.0)))
        }
        assertEquals(TraceLegKind.Bridged, joined.kind)
        val round = listOf(Grid.at(0.0), Grid.at(0.0, 9_000.0), Grid.at(2_500.0, 9_000.0), Grid.at(2_500.0))
        val detour = TracePlanner.leg(first, last, listOf(round)) { _, _ ->
            listOf(listOf(Grid.at(4_000.0), Grid.at(6_000.0)))
        }
        assertEquals(TraceLegKind.Straight, detour.kind)
    }
}

class TraceLinkerTest {
    private val main = run(Grid.station("A", 0.0), Grid.station("J", 5_000.0), Grid.station("K", 20_000.0))
    private val first = run(Grid.station("J", 5_000.0), Grid.station("B", 8_000.0, 3_000.0))
    private val second = run(Grid.station("K", 20_000.0), Grid.station("C", 14_000.0, 3_000.0))

    private fun run(vararg stations: StationSummary): TraceRun =
        TracePlanner.run(stations.toList(), emptyList()) { _, _ -> emptyList() }

    private fun track(kind: TraceLegKind, way: Coordinate? = null): Track = { start, end ->
        TraceLeg(kind, listOfNotNull(start.coordinate, way, end.coordinate))
    }

    @Test
    fun twoBranchesOnOneTrackAreJoinedOnce() {
        val runs = TraceLinker.linked(listOf(listOf(main), listOf(first), listOf(second)), track(TraceLegKind.Own))
        val ids = runs.map { run -> run.stations.map { it.id } }
        assertEquals(listOf(listOf("A", "J", "K"), listOf("J", "B", "C"), listOf("K", "C")), ids)
        assertEquals(Grid.at(14_000.0, 3_000.0), runs[1].dots.last())
        assertEquals(listOf("A", "K"), LineTrace(runs).ends.map { it.station.id })
    }

    @Test
    fun branchesWithoutTrackOrWithADetourStayApart() {
        val groups = listOf(listOf(main), listOf(first), listOf(second))
        assertEquals(listOf(main, first, second), TraceLinker.linked(groups, track(TraceLegKind.Straight)))
        val detour = track(TraceLegKind.Own, Grid.at(11_000.0, 9_000.0))
        assertEquals(listOf(main, first, second), TraceLinker.linked(groups, detour))
    }

    @Test
    fun branchesOfOneJunctionAndFarOnesStayApart() {
        val together = TraceLinker.linked(listOf(listOf(main), listOf(first, second)), track(TraceLegKind.Own))
        assertEquals(listOf(main, first, second), together)
        val far = run(
            Grid.station("K", 20_000.0),
            Grid.station("D", 59_000.0, 3_000.0),
            Grid.station("C", 60_000.0, 3_000.0),
        )
        val apart = TraceLinker.linked(listOf(listOf(main), listOf(first), listOf(far)), track(TraceLegKind.Own))
        assertEquals(listOf(main, first, far), apart)
    }

    @Test
    fun aBranchThatCameBackToTheMainLineIsNotJoinedToAnother() {
        val round = run(
            Grid.station("J", 5_000.0),
            Grid.station("B", 8_000.0, 3_000.0),
            Grid.station("K", 20_000.0),
        )
        val other = run(Grid.station("A", 0.0), Grid.station("D", 21_000.0, 3_000.0))
        val runs = TraceLinker.linked(listOf(listOf(main), listOf(round), listOf(other)), track(TraceLegKind.Own))
        assertEquals(round, runs[1])
    }
}

class LineTraceTest {
    @Test
    fun theNaraLineRunsOnTrackFromKyotoToNara() {
        val trace = LineSample.nara.trace
        val legs = trace.runs.flatMap { it.legs }
        assertEquals(20, legs.size)
        assertTrue(legs.none { it.kind == TraceLegKind.Straight })
        assertEquals(2, legs.count { it.kind == TraceLegKind.Borrowed })
        assertEquals(1, trace.paths.size)
        assertEquals(21, trace.stations.size)
        val stations = LineSampleStops.naraStops.map { it.station.coordinate }
        assertTrue(trace.stations.zip(stations).all { (dot, station) -> dot.meters(station) <= TraceGeometry.NEAR })
        assertEquals(listOf(trace.paths[0].first(), trace.paths[0].last()), trace.ends.map { it.point })
        assertEquals(listOf("京都駅", "奈良駅"), trace.ends.map { it.station.name.japanese })
        assertEquals(listOf(true, true), trace.ends.map { it.isMain })
        assertTrue(trace.usesShape)
        assertNotNull(trace.area)
    }

    @Test
    fun theKyotoLineBorrowsTheTrackOutOfKyotoStation() {
        val legs = LineSample.kyoto.trace.runs.flatMap { it.legs }
        assertEquals(TraceLegKind.Borrowed, legs.first().kind)
        assertTrue(legs.drop(1).all { it.kind == TraceLegKind.Own })
    }

    @Test
    fun withoutAShapeTheStationsAreJoinedAndBranchesStartAtTheirJunction() {
        val trace = LineSample.suigun.trace
        assertTrue(!trace.usesShape)
        assertEquals(2, trace.paths.size)
        val junction = LineSampleStops.suigunStops.first { it.station.id == LineSampleStops.JUNCTION }
        assertEquals(junction.station.coordinate, trace.paths[1].first())
        assertEquals(10, trace.paths[1].size)
        val main = LineSampleStops.suigunMain.map { it.station.coordinate }
        val branch = LineSampleStops.suigunBranch.map { it.station.coordinate }
        assertEquals(listOf(main.first(), main.last(), branch.last()), trace.ends.map { it.point })
        assertEquals(listOf(true, true, false), trace.ends.map { it.isMain })
    }

    @Test
    fun linesAroundCountAsShapesToo() {
        val nearby = listOf(listOf(Grid.at(0.0), Grid.at(100.0)))
        assertTrue(LineSample.suigun.trace.copy(nearby = nearby).usesShape)
    }

    @Test
    fun aLineWithoutStopsOrShapeHasNothingToDraw() {
        val trace = plan(emptyList())
        assertEquals(LineTrace(), trace)
        assertTrue(trace.paths.isEmpty() && trace.stations.isEmpty() && trace.ends.isEmpty())
        assertTrue(!trace.usesShape)
        assertNull(trace.area)
    }

    @Test
    fun aDetachedPieceHasBothOfItsEnds() {
        val part = listOf(stop(3, "C", 37.0), stop(4, "D", 38.0)).map { it.copy(branch = "part-2") }
        val trace = plan(listOf(stop(1, "A", 35.0), stop(2, "B", 36.0)) + part)
        assertEquals(listOf("A", "B", "C", "D"), trace.ends.map { it.station.id })
        assertEquals(listOf(true, true, false, false), trace.ends.map { it.isMain })
    }

    @Test
    fun aSingleStationIsOneEnd() {
        val trace = plan(listOf(stop(1, "A", 35.0)))
        assertEquals(listOf("A"), trace.ends.map { it.station.id })
        assertTrue(trace.paths.isEmpty())
    }

    private fun plan(stops: List<LineStop>): LineTrace =
        LineTrace.plan(LineProfile(LineSample.naraLine, stops), emptyList()) { _, _ -> emptyList() }

    private fun stop(sequence: Int, id: String, latitude: Double): LineStop =
        LineSampleStops.stop(sequence, id, LocalizedText(id, id), Coordinate(latitude, 135.0), code = null)
}

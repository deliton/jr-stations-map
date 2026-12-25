package net.sakurabit.japanstationmap.core.data

import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Test

class LineProfileTest {
    private val library = Bundled.library

    private fun profile(id: String): LineProfile = runBlocking { checkNotNull(library.line(id)) }

    @Test
    fun aPopularLineNamesTheOfficialLinesItRunsOver() {
        val profile = profile(KYOTO_LINE)
        assertTrue(profile.isPopularName)
        assertEquals("A", profile.symbol)
        val section = profile.sections.first()
        assertEquals(TOKAIDO_WEST, section.line.id)
        assertEquals("京都駅", section.start.japanese)
        assertEquals("大阪駅", section.end.japanese)
        assertEquals("JR-A31", profile.stops.first().code)
        assertTrue(profile.covering.isEmpty())
    }

    @Test
    fun anOfficialLineKnowsThePopularNamesOfItsStretches() {
        val profile = profile(TOKAIDO_WEST)
        assertTrue(!profile.isPopularName)
        assertTrue(profile.sections.isEmpty())
        assertEquals(listOf("琵琶湖線", "JR京都線", "JR宝塚線", "JR神戸線"), profile.covering.map { it.name.japanese })
        val kyoto = LineLayout.stretches(profile).first { it.line.id == KYOTO_LINE }
        assertEquals("京都駅", kyoto.start.name.japanese)
        assertEquals("大阪駅", kyoto.end.name.japanese)
    }

    @Test
    fun branchesAreGroupedUnderTheirJunction() {
        val profile = profile(SUIGUN)
        val groups = LineLayout.groups(profile)
        assertEquals(2, groups.size)
        assertEquals("上菅谷駅", profile.branchNames[LineSampleStops.JUNCTION]?.japanese)
        assertEquals(LineGroupKind.Branch(profile.branchNames[LineSampleStops.JUNCTION]), groups.last().kind)
        assertEquals(profile.stops.size, groups.sumOf { it.stops.size })
    }

    @Test
    fun theNaraLineIsDrawnOnTrackAllTheWayToNara() {
        val profile = profile(Bundled.NARA_LINE)
        val legs = profile.trace.runs.flatMap { it.legs }
        assertTrue(legs.none { it.kind == TraceLegKind.Straight })
        assertTrue(legs.any { it.kind == TraceLegKind.Borrowed })
        val end = profile.trace.paths.first().last()
        assertTrue(end.meters(profile.stops.last().station.coordinate) <= TraceGeometry.NEAR)
        assertEquals(end, profile.trace.ends.last().point)
    }

    @Test
    fun theYamanoteLineAndTheOsakaLoopGoTheShortWayRound() {
        for (trace in listOf(YAMANOTE, OSAKA_LOOP).map { profile(it).trace }) {
            val legs = trace.runs.flatMap { it.legs }
            assertTrue(legs.none { it.kind == TraceLegKind.Straight })
            assertTrue(legs.all { ratio(it) < 3 })
            assertNotNull(trace.runs.first().closing)
            assertEquals(1, trace.ends.size)
        }
    }

    @Test
    fun everyLineIsDrawnFromItsFirstStationToItsLast() {
        val profiles = Bundled.ids("SELECT id FROM line ORDER BY id").map(::profile)
        assertTrue(profiles.size > 200)
        for (profile in profiles) {
            val runs = TracePlanner.stationRuns(profile).flatten()
            assertEquals(runs.size, profile.trace.runs.size)
            assertNotNull(profile.trace.area)
            for ((run, stations) in profile.trace.runs.zip(runs)) {
                assertEquals(stations, run.stations.take(stations.size))
                assertDotsSitOnStations(run)
                assertTrue(run.legs.all { ratio(it) < 4 })
            }
        }
        val straight = profiles.flatMap { it.trace.runs }.flatMap { it.legs }.count { it.kind == TraceLegKind.Straight }
        assertTrue("$straight straight legs", straight < 15)
        val loops = profiles.filter { profile -> profile.trace.runs.any { it.closing != null } }.map { it.line.id }
        assertEquals(setOf(YAMANOTE, OSAKA_LOOP), loops.toSet())
    }

    private fun assertDotsSitOnStations(run: TraceRun) {
        assertEquals(run.stations.size, run.dots.size)
        val gaps = run.dots.zip(run.stations) { dot, station -> dot.meters(station.coordinate) }
        assertTrue(gaps.all { it <= TraceGeometry.NEAR + 1 })
        if (run.legs.isEmpty()) return
        assertEquals(run.dots.first(), run.points.first())
        assertEquals(run.closing?.points?.last() ?: run.dots.last(), run.points.last())
    }

    private fun ratio(leg: TraceLeg): Double {
        val straight = leg.points.first().meters(leg.points.last())
        return if (straight < 300) 1.0 else TraceGeometry.length(leg.points) / straight
    }

    @Test
    fun theOtherLinesAroundAreDrawnBehind() {
        val trace = profile(Bundled.NARA_LINE).trace
        val visible = TraceFrame(checkNotNull(trace.area), LineQueries.WIDEST_CARD).visible.grown(0.25)
        val everything = library.lines.shapes(LineQueries.TRACE_ZOOM)
        assertTrue(trace.nearby.size > 5 && trace.nearby.size < everything.size / 2)
        assertTrue(trace.nearby.mapNotNull(TraceArea::of).all { it.meets(visible) })
        assertTrue(library.lines.network(LineTrace(), besides = "").isEmpty())
    }

    @Test
    fun aLongLineUsesTheCoarseShapesOfTheOthers() {
        val nearby = profile("Q1135170-jr-west").trace.nearby
        val coarse = library.lines.shapes(0).map { it.points }.toSet()
        assertTrue(nearby.isNotEmpty())
        assertTrue(coarse.containsAll(nearby))
    }

    @Test
    fun bothBranchesOfTheNaritaLineLeaveFromNarita() {
        val profile = profile("Q1070027-jr-east")
        val groups = TracePlanner.stationRuns(profile).map { group ->
            group.map { run -> run.map { it.name.japanese } }
        }
        assertEquals(3, groups.size)
        assertEquals(listOf(listOf("成田駅", "空港第2ビル駅", "成田空港駅")), groups[1])
        assertEquals("成田駅", groups[2].first().first())
        assertEquals(listOf("佐倉駅", "松岸駅", "成田空港駅", "我孫子駅"), ends(profile))
        assertEquals(listOf("成田駅", "成田駅"), profile.branchNames.values.map { it.japanese })
    }

    @Test
    fun branchesThatReachForEachOtherAreJoined() {
        assertEquals(listOf("鳥栖駅", "長崎駅"), ends(profile("Q1078117-jr-kyushu")))
        assertEquals(listOf("函館駅", "旭川駅"), ends(profile("Q1151119-jr-hokkaido")))
        assertEquals(listOf("東京駅", "熱海駅", "羽沢横浜国大駅"), ends(profile("Q1190152-jr-east")))
    }

    private fun ends(profile: LineProfile): List<String> = profile.trace.ends.map { it.station.name.japanese }

    @Test
    fun linesAskedByIdComeBackInTheSameOrder() {
        assertEquals(
            listOf(SUIGUN, KYOTO_LINE),
            library.lines.lines(listOf(SUIGUN, "missing", KYOTO_LINE)).map {
                it.id
            }
        )
        assertTrue(library.lines.lines(emptyList()).isEmpty())
        assertTrue(library.lines.branchNames(emptyList()).isEmpty())
    }

    private companion object {
        const val KYOTO_LINE = "Q1195820-jr-west"
        const val TOKAIDO_WEST = "Q1190152-jr-west"
        const val SUIGUN = "Q1056202-jr-east"
        const val YAMANOTE = "Q693036-jr-east"
        const val OSAKA_LOOP = "Q1142127-jr-west"
    }
}

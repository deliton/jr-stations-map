package net.sakurabit.japanstationmap.feature.map

import kotlinx.coroutines.test.runTest
import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.LineKind
import net.sakurabit.japanstationmap.core.data.LinePath
import net.sakurabit.japanstationmap.core.data.MapRegion
import net.sakurabit.japanstationmap.core.data.PlanePoint
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class ShinkansenRouteTest {
    private val screen = PlaneBox(0.0, 0.0, 400.0, 800.0)

    private fun points(vararg pairs: Pair<Number, Number>) =
        pairs.map { PlanePoint(it.first.toDouble(), it.second.toDouble()) }

    private fun piece(
        line: String,
        vararg pairs: Pair<Number, Number>,
    ) = ShinkansenPiece(line, points(*pairs))

    @Test
    fun piecesOfOneLineBecomeOneRoute() {
        val joined =
            ShinkansenRoute.joined(
                listOf(
                    piece("a", 0 to 0, 10 to 0),
                    piece("a", 10 to 1, 20 to 0),
                    piece("a", 90 to 0, 99 to 0),
                    piece("b", 99 to 0, 120 to 0),
                    piece("b", 1 to 1),
                ),
            )
        val expected =
            listOf(points(0 to 0, 10 to 0, 20 to 0), points(90 to 0, 99 to 0), points(99 to 0, 120 to 0))
        assertEquals(expected, joined)
    }

    @Test
    fun crowdedPointsAreDroppedButTheEndsStay() {
        val path = points(0 to 0, 0.5 to 0, 1 to 0, 2 to 0, 2.2 to 0, 10 to 0, 10.1 to 0)
        assertEquals(points(0 to 0, 2 to 0, 10 to 0, 10.1 to 0), ShinkansenRoute.thinned(path))
        assertEquals(2, ShinkansenRoute.thinned(points(0 to 0, 0.1 to 0)).size)
        assertTrue(ShinkansenRoute.thinned(emptyList()).isEmpty())
    }

    @Test
    fun onlyTheStretchesOnTheScreenAreKept() {
        val path = points(-900 to 50, -500 to 50, -10 to 50, 300 to 50, 900 to 50, 900 to 700, 300 to 700)
        val expected = listOf(points(-10 to 50, 300 to 50, 900 to 50), points(900 to 700, 300 to 700))
        assertEquals(expected, ShinkansenRoute.visible(path, screen))
        assertEquals(1, ShinkansenRoute.visible(points(-50 to 300, 900 to 300), screen).size)
        assertTrue(ShinkansenRoute.visible(points(500 to 0, 600 to 800), screen).isEmpty())
    }

    @Test
    fun aStubTooShortForTheWindIsLeftOut() {
        val line = piece("b", 0 to 100, 200 to 100)
        assertEquals(listOf(line.points), ShinkansenRoute.routes(listOf(piece("a", 0 to 0, 20 to 0), line), screen))
    }

    @Test
    fun theWindBlowsOnTheRightOfTheLine() {
        val east = ShinkansenRoute.beside(points(0 to 10, 50 to 10, 100 to 10), 7.5)
        assertEquals(points(0 to 17.5, 50 to 17.5, 100 to 17.5), east)
        assertEquals(points(2.5 to 0, 2.5 to 90), ShinkansenRoute.beside(points(10 to 0, 10 to 90), 7.5))
        assertEquals(points(1 to 1), ShinkansenRoute.beside(points(1 to 1), 5.0))
    }

    @Test
    fun distancesAreMeasuredToTheSegments() {
        val path = points(0 to 0, 100 to 0, 100 to 0)
        assertNear(100.0, ShinkansenRoute.length(path))
        assertTrue(ShinkansenRoute.passes(path, 12.5, PlanePoint(50.0, 12.0)))
        assertFalse(ShinkansenRoute.passes(path, 11.5, PlanePoint(50.0, 12.0)))
        assertTrue(ShinkansenRoute.passes(path, 5.5, PlanePoint(103.0, 4.0)))
        assertFalse(ShinkansenRoute.passes(path, 4.5, PlanePoint(103.0, 4.0)))
        assertFalse(ShinkansenRoute.passes(emptyList(), 100.0, PlanePoint(0.0, 0.0)))
    }

    private fun place(step: Int) = Coordinate(35.0, 139 + step / 100.0)

    private fun path(
        id: String,
        track: List<Coordinate>,
        kind: LineKind = LineKind.Shinkansen,
    ) = LinePath(id, id, null, track, kind = kind)

    @Test
    fun aTrackSharedByTwoLinesIsLitOnce() {
        val shared = listOf(place(1), place(2), place(3))
        val lines =
            listOf(
                path("a", shared),
                path("b", listOf(place(0)) + shared + place(4) + place(5)),
                path("c", shared.reversed()),
                path("d", listOf(place(6), place(7)), LineKind.Conventional),
            )
        val lit = ExpressPath.unshared(lines)
        assertEquals(listOf("a 0", "b 0", "b 1"), lit.map { it.id })
        assertEquals(listOf(3, 2, 3), lit.map { it.coordinates.size })
    }

    @Test
    fun theLinesOutOfTokyoAreLitOnceWhereTheyShareTheTrack() =
        runTest {
            val model = MapFixtures.model()
            model.show(MapRegion(Coordinate(35.63, 139.68), 0.43, 0.43))
            val legs =
                model.express.flatMap { path ->
                    path.coordinates.zipWithNext { start, end -> ExpressPath.leg(start, end) }
                }
            val all = model.lines.filter { it.isExpress }.sumOf { it.path.coordinates.size - 1 }
            assertEquals(legs.size, legs.toSet().size)
            assertTrue(legs.size < all)
            assertEquals(model.express.size, model.express.map { it.id }.toSet().size)
        }
}

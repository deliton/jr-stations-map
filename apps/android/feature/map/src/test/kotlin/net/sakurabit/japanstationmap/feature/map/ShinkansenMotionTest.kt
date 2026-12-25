package net.sakurabit.japanstationmap.feature.map

import kotlinx.coroutines.test.runTest
import net.sakurabit.japanstationmap.core.data.LineDetail
import net.sakurabit.japanstationmap.core.data.PlanePoint
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import kotlin.time.Duration.Companion.milliseconds

class ShinkansenMotionTest {
    private val map = SampleMap()
    private val motion = ShinkansenMotion()

    private fun line(
        id: String,
        from: Pair<Int, Int>,
        to: Pair<Int, Int>,
    ) = ExpressPath(
        id,
        id,
        listOf(from, to).map { (x, y) -> map.place(PlanePoint(x.toDouble(), y.toDouble())) },
    )

    @Test
    fun aShortDragMovesTheLinesAndALongOneDrawsThemAgain() {
        val lines = listOf(line("a", -500 to 300, 900 to 420))
        motion.show(lines, LineDetail.Near) { map.frame }
        val drawn = motion.scene
        assertEquals(1, drawn.routes.size)
        assertTrue(motion.drift.isIdentity)

        motion.follow(lines) { SampleMap(center = PlanePoint(878_002.0, 397_000.0)).frame }
        assertEquals(drawn, motion.scene)
        assertNear(-20.0, motion.drift.apply(PlanePoint(0.0, 0.0)).x)

        motion.follow(lines) { SampleMap(center = PlanePoint(878_020.0, 397_000.0)).frame }
        assertTrue(motion.drift.isIdentity)
        assertTrue(motion.scene.routes[0][0].x < drawn.routes[0][0].x - 190)
    }

    @Test
    fun aPinchDrawsTheLinesAgainAtTheirOwnWidth() {
        val lines = listOf(line("a", 0 to 300, 390 to 420))
        motion.show(lines, LineDetail.Near) { map.frame }
        motion.follow(lines) { SampleMap(pointsPerUnit = 10.5).frame }
        assertFalse(motion.drift.isIdentity)
        motion.follow(lines) { SampleMap(pointsPerUnit = 14.0).frame }
        assertTrue(motion.drift.isIdentity)
        assertTrue(ShinkansenRoute.length(motion.scene.routes[0]) > 540)
    }

    @Test
    fun aMapWithoutTheShinkansenHasNothingToDraw() {
        val line = line("a", 0 to 300, 390 to 420)
        var asked = 0
        val place = {
            asked += 1
            map.frame
        }
        motion.show(emptyList(), LineDetail.Near, place)
        motion.follow(emptyList(), place)
        assertEquals(ShinkansenScene(), motion.scene)
        assertFalse(motion.isRunning)
        assertEquals(0, asked)
        motion.follow(listOf(line), place)
        assertEquals(1, motion.scene.routes.size)
        assertTrue(motion.isRunning)
        assertEquals(1, asked)
        motion.show(listOf(line), LineDetail.Overview) { map.frame }
        assertFalse(motion.scene.isClose)
        motion.follow(listOf(line)) { null }
        assertTrue(motion.scene.routes.isEmpty())
        motion.show(listOf(line), LineDetail.Near) { map.frame }
        motion.follow(emptyList()) { map.frame }
        assertTrue(motion.scene.routes.isEmpty())
    }

    @Test
    fun aMapThatIsNotReadyYetIsAskedAgain() =
        runTest {
            var asked = 0
            motion.catchUp(0.milliseconds) { map.frame }
            motion.show(listOf(line("a", 0 to 0, 390 to 420)), LineDetail.Near) { null }
            motion.catchUp(0.milliseconds) { null }
            assertTrue(motion.scene.routes.isEmpty())
            motion.catchUp(0.milliseconds) {
                asked += 1
                map.frame.takeIf { asked >= 3 }
            }
            assertEquals(1, motion.scene.routes.size)
            assertEquals(3, asked)
        }

    @Test
    fun onlyMarksOnTheLineAreCutOutOfIt() {
        motion.show(listOf(line("a", 0 to 300, 390 to 300)), LineDetail.Near) { map.frame }
        val spots = listOf(PlanePoint(100.0, 305.0), PlanePoint(100.0, 600.0))
        motion.cover(spots.map { MapCover.circle(map.place(it), 10.0) })
        assertEquals(1, motion.scene.holes.size)
        assertNear(
            305.0,
            motion.scene.holes
                .first()
                .box.middle.y,
        )
        motion.cover(emptyList())
        assertTrue(motion.scene.holes.isEmpty())
    }

    @Test
    fun aNewSizeDrawsTheLinesAcrossIt() {
        motion.show(listOf(line("a", 0 to 1000, 390 to 1000)), LineDetail.Near) { map.frame }
        assertTrue(motion.scene.routes.isEmpty())
        motion.fit(PlaneBox(0.0, 0.0, 393.0, 1100.0))
        assertEquals(1, motion.scene.routes.size)
        assertEquals(PlanePoint(196.5, 550.0), motion.middle)
    }
}

package net.sakurabit.japanstationmap.feature.map

import androidx.compose.animation.core.tween
import androidx.compose.runtime.BroadcastFrameClock
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.launch
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

@OptIn(ExperimentalCoroutinesApi::class)
class SheetPullTest {
    private var opened = 0
    private var closed = 0
    private val actions = SheetActions(open = { opened += 1 }, close = { closed += 1 })
    private val pull =
        SheetPull().apply {
            rest = 210.0
            full = 810.0
        }

    @Test
    fun distanceOrSpeedDecides() {
        val outcomes =
            mapOf(
                SheetRelease.Open to listOf(200 to 0, 600 to 0, 30 to 800, 300 to -399),
                SheetRelease.Close to listOf(-70 to 0, -30 to -800, -150 to 399),
                SheetRelease.Rest to
                    listOf(
                        0 to 0,
                        199 to 0,
                        30 to 799,
                        20 to 2000,
                        300 to -400,
                        -69 to 0,
                        -30 to -799,
                        -20 to -2000,
                        -150 to 400,
                    ),
            )
        for ((expected, ends) in outcomes) {
            for ((distance, speed) in ends) {
                assertEquals("$distance $speed", expected, pull.release(distance.toDouble(), speed.toDouble()))
            }
        }
    }

    @Test
    fun thePointsFitShortAndTallSheets() {
        assertNear(600.0, pull.room)
        pull.rest = 900.0
        assertNear(0.0, pull.room)
        assertNear(60.0, pull.openPoint)
        assertNear(120.0, pull.closePoint)
        pull.rest = 60.0
        assertNear(40.0, pull.closePoint)
        assertNear(810 * 0.75, pull.ceiling)
        assertEquals(Double.POSITIVE_INFINITY, SheetPull().ceiling, 0.0)
    }

    private fun state() = listOf(pull.lift, pull.drop, pull.reveal, pull.radius)

    @Test
    fun theSheetFollowsTheFingerWithinTheScreen() {
        val states =
            mapOf(
                90.0 to listOf(90.0, 0.0, 0.0, 24.0),
                280.0 to listOf(280.0, 0.0, 0.5, 24.0),
                5000.0 to listOf(600.0, 0.0, 1.0, 0.0),
                -50.0 to listOf(0.0, 50.0, 0.0, 24.0),
                -5000.0 to listOf(0.0, 210.0, 0.0, 24.0),
            )
        for ((distance, state) in states) {
            pull.follow(distance, canOpen = true)
            assertEquals("$distance", state, state())
        }
    }

    @Test
    fun aShortPullOrACancelledOneGoesBack() =
        runTest {
            for (drag in listOf(SheetDrag.Ended(120.0, 0.0), SheetDrag.Ended(-40.0, 0.0), SheetDrag.Cancelled)) {
                pull.follow(120.0, canOpen = true)
                pull.finish(drag, actions, null)
                assertNear(0.0, pull.travel)
            }
            assertEquals(0, opened + closed)
        }

    @Test
    fun pullingDownClosesOnce() =
        runTest {
            pull.follow(-100.0, canOpen = true)
            pull.finish(SheetDrag.Ended(-100.0, 0.0), actions, null)
            assertEquals(1, closed)
            assertEquals(0, opened)
            assertNear(100.0, pull.drop)
        }

    @Test
    fun pullingUpFillsTheScreenAndThenOpensOnce() =
        runTest {
            val clock = BroadcastFrameClock()
            pull.follow(260.0, canOpen = true)
            launch(clock) { pull.finish(SheetDrag.Ended(260.0, 0.0), actions, tween(100)) }
            runCurrent()
            assertTrue(pull.isOpening)
            pull.follow(-100.0, canOpen = true)
            assertNear(260.0, pull.lift)
            assertEquals(0, opened)
            for (frame in 0L..12L) {
                clock.sendFrame(frame * 16_000_000)
                runCurrent()
            }
            assertEquals(1, opened)
            assertNear(pull.room, pull.lift)
            pull.reset()
            assertNear(0.0, pull.travel)
            assertFalse(pull.isOpening)
        }

    @Test
    fun reducedMotionOpensWithoutFillingTheScreen() =
        runTest {
            pull.follow(260.0, canOpen = true)
            pull.finish(SheetDrag.Ended(260.0, 0.0), actions, null)
            assertEquals(1, opened)
            assertNear(260.0, pull.lift)
        }

    @Test
    fun aSheetWithNothingToOpenOnlyGoesDown() =
        runTest {
            val closing = SheetActions(open = null, close = { closed += 1 })
            pull.follow(260.0, canOpen = false)
            assertNear(0.0, pull.lift)
            pull.finish(SheetDrag.Ended(260.0, 0.0), closing, null)
            assertFalse(pull.isOpening)
            pull.follow(-80.0, canOpen = false)
            assertNear(80.0, pull.drop)
            pull.finish(SheetDrag.Ended(-80.0, 0.0), closing, null)
            assertEquals(1, closed)
        }
}

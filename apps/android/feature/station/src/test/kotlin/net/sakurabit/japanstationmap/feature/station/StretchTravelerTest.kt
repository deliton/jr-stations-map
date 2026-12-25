package net.sakurabit.japanstationmap.feature.station

import androidx.compose.runtime.BroadcastFrameClock
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.delay
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.advanceTimeBy
import kotlinx.coroutines.test.runTest
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

@OptIn(ExperimentalCoroutinesApi::class)
class StretchTravelerTest {
    private val left = mutableListOf<String>()
    private val state = StationPageState(StationPreview.lines)
    private val stretch get() = state.stretch("jr-kyoto")

    private fun TestScope.traveler(isLoaded: Boolean = true, reduceMotion: Boolean = false): StretchTraveler {
        val clock = BroadcastFrameClock()
        backgroundScope.launch {
            while (isActive) {
                delay(16)
                clock.sendFrame(testScheduler.currentTime * 1_000_000)
            }
        }
        val actions = StationLineActions(
            scope = CoroutineScope(backgroundScope.coroutineContext + clock),
            pin = PagePin(),
            onDepart = { left.add(it.station.id) },
            onLeave = { isLoaded }
        )
        return StretchTraveler("jr-kyoto", state, actions, reduceMotion)
    }

    @Test
    fun arrowsMoveTheDotWithoutLeavingTheStation() = runTest {
        val traveler = traveler()
        traveler.forward()
        assertEquals(2, stretch.focus)
        assertTrue(stretch.isMoving)
        advanceTimeBy(2_000)
        assertTrue(stretch.isCentered && !stretch.isMoving)
        assertEquals(2f, traveler.motion.center)
        traveler.open(2)
        assertEquals(2, stretch.focus)
        traveler.open(1)
        advanceTimeBy(2_000)
        assertTrue(stretch.isCentered && !stretch.isMoving)
        assertEquals(1, stretch.focus)
        traveler.back()
        traveler.back()
        advanceTimeBy(2_000)
        assertEquals(0, stretch.focus)
        assertEquals(1, stretch.here)
        assertTrue(left.isEmpty())
    }

    @Test
    fun theDotTravelsBeforeTheStripGlides() = runTest {
        val traveler = traveler()
        traveler.forward()
        advanceTimeBy(300)
        assertTrue(stretch.isMoving)
        assertEquals(1f, traveler.motion.center)
        advanceTimeBy(120)
        assertFalse(stretch.isMoving)
        assertEquals(2f, traveler.motion.marker)
        assertTrue(traveler.motion.center < 2f)
        advanceTimeBy(400)
        assertEquals(2f, traveler.motion.center)
    }

    @Test
    fun aSecondStepBeforeTheFirstArrivesGoesOn() = runTest {
        val traveler = traveler()
        traveler.forward()
        advanceTimeBy(100)
        traveler.forward()
        advanceTimeBy(2_000)
        assertEquals(3, stretch.focus)
        assertTrue(stretch.isCentered && !stretch.isMoving)
        assertEquals(3f, traveler.motion.marker)
    }

    @Test
    fun anEmptyDotLeavesAndComesBackWhenTheStationDoesNotLoad() = runTest {
        traveler().open(2)
        assertTrue(stretch.isLeaving)
        assertEquals(listOf("Q1071821"), left)
        advanceTimeBy(2_000)
        assertFalse(stretch.isMoving)
        assertEquals(3, stretch.position)
        state.setStretch("jr-kyoto", stretch.returnHere())
        traveler(isLoaded = false).open(2)
        advanceTimeBy(2_000)
        assertFalse(stretch.isLeaving)
        assertEquals(1, stretch.focus)
    }

    @Test
    fun withoutAnimationTheDotIsThereAtOnce() = runTest {
        val traveler = traveler(reduceMotion = true)
        traveler.forward()
        advanceTimeBy(1)
        assertTrue(stretch.isCentered)
        assertEquals(3, stretch.position)
        assertEquals(2f, traveler.motion.marker)
    }

    @Test
    fun theStripCentresAfterThePageAroundItIsShown() = runTest {
        state.setStretch("jr-kyoto", stretch.depart(2, leaving = true).landed())
        val traveler = traveler()
        val clock = BroadcastFrameClock()
        backgroundScope.launch {
            while (isActive) {
                delay(16)
                clock.sendFrame(testScheduler.currentTime * 1_000_000)
            }
        }
        backgroundScope.launch(clock) { traveler.land() }
        advanceTimeBy(200)
        assertEquals(1f, traveler.motion.center)
        assertTrue(stretch.isCentered)
        advanceTimeBy(500)
        assertEquals(2f, traveler.motion.center)
    }
}

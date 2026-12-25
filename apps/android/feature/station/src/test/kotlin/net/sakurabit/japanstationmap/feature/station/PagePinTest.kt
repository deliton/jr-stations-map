package net.sakurabit.japanstationmap.feature.station

import kotlinx.coroutines.test.runTest
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class PagePinTest {
    @Test
    fun aPageThatNeverPlacesTheLineKeepsItsPosition() = runTest {
        val pin = PagePin()
        pin.align("line", 300.0)
        assertEquals(0.0, pin.stretch, 0.0)
        assertEquals(0.0, pin.filler, 0.0)
        assertFalse(pin.claimLanding("other"))
        assertTrue(pin.claimLanding("line"))
        assertFalse(pin.claimLanding("line"))
    }

    @Test
    fun aPageThatDoesNotFollowTheScrollStopsTrying() = runTest {
        val pin = PagePin()
        pin.tops["line"] = 300.0
        pin.align("line", 100.0)
        assertEquals(200.0, pin.filler, 0.0)
        assertEquals(200.0 * PagePin.PATIENCE, pin.target, 0.0)
    }

    @Test
    fun aPageThatScrollsStopsWhenTheLineIsInPlace() = runTest {
        val pin = PagePin()
        pin.heights = PageHeights(content = 2000.0, view = 800.0)
        pin.tops["line"] = 700.0
        pin.scrollTo = { pin.tops["line"] = 700.0 - it }
        pin.align("line", 420.0)
        assertEquals(280.0, pin.target, 0.0)
        assertEquals(420.0, pin.tops["line"])
    }

    @Test
    fun thePlanStretchesThePhotoOrFillsTheEndWhenThePageIsShort() {
        val heights = PageHeights(content = 1000.0, view = 800.0)
        assertEquals(PinPlan(offset = 150.0, stretch = 0.0, filler = 0.0), PinPlan.of(150.0, heights))
        assertEquals(150.0, PinPlan.of(350.0, heights).filler, 0.0)
        assertEquals(PinPlan(offset = 0.0, stretch = 90.0, filler = 0.0), PinPlan.of(-90.0, heights))
    }
}

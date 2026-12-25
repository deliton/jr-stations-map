package net.sakurabit.japanstationmap.feature.map

import net.sakurabit.japanstationmap.core.design.SoftStroke
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class ShinkansenLookTest {
    @Test
    fun stackedStrokesFadeLikeTheBlurInTheDesign() {
        val strokes = SoftStroke.blurred(width = 16.0, blur = 5.0, opacity = 0.55, steps = 12)
        for (distance in listOf(0.5, 3.0, 5.5, 8.0, 10.5, 13.0, 15.5)) {
            val seen = strokes.filter { it.width / 2 > distance }.fold(1.0) { left, stroke ->
                left *
                    (1 - stroke.opacity)
            }
            val edge = SoftStroke.normal((distance + 8) / 5) - SoftStroke.normal((distance - 8) / 5)
            assertEquals("$distance points from the line", 0.55 * edge, 1 - seen, 0.06)
        }
        assertEquals(3, ShinkansenLook.glow.size)
        assertTrue(ShinkansenLook.glow.all { it.opacity > 0 && it.opacity < 0.55 })
    }

    @Test
    fun theWindRepeatsWithoutAJump() {
        assertNear(520 * ShinkansenLook.UNIT, ShinkansenWind.period, 0.001)
        assertEquals(0, ShinkansenWind.pattern.size % 2)
    }

    @Test
    fun theWindIsThinnerThanTheLineAndOutsideItsCasing() {
        assertTrue(ShinkansenWind.WIDTH < ShinkansenLook.CORE / 3)
        assertTrue(ShinkansenWind.OFFSET - ShinkansenWind.WIDTH / 2 > ShinkansenLook.CASING / 2)
    }

    @Test
    fun silverGoesFromDullToWhite() {
        assertEquals(ShinkansenSilver.dull, ShinkansenSilver.tone(0.0))
        assertEquals(ShinkansenSilver.silver, ShinkansenSilver.tone(ShinkansenSilver.TURN))
        assertEquals(ShinkansenSilver.white, ShinkansenSilver.tone(1.0))
        assertEquals(ShinkansenSilver.tone(0.0), ShinkansenSilver.tone(-1.0))
        val reds = (0..8).map { ShinkansenSilver.onCasing(it / 8.0).red }
        assertEquals(reds.sorted(), reds)
        assertTrue(ShinkansenSilver.onCasing(0.0).alpha == 1.0)
    }
}

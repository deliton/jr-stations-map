package net.sakurabit.japanstationmap.feature.map

import androidx.activity.ComponentActivity
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.toPixelMap
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.test.captureToImage
import androidx.compose.ui.test.junit4.v2.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.unit.dp
import androidx.test.ext.junit.runners.AndroidJUnit4
import kotlin.math.abs
import kotlin.math.roundToInt
import net.sakurabit.japanstationmap.core.data.LineDetail
import net.sakurabit.japanstationmap.core.data.PlanePoint
import net.sakurabit.japanstationmap.core.design.LocalHoldsMotion
import net.sakurabit.japanstationmap.core.design.LocalReduceMotion
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode

@RunWith(AndroidJUnit4::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
@Config(sdk = [36], qualifiers = "en-rUS-w393dp-h852dp-mdpi")
class ShinkansenWindTest {
    @get:Rule
    val rule = createAndroidComposeRule<ComponentActivity>()
    private val map = SampleMap()
    private val motion = ShinkansenMotion()
    private val line = ExpressPath("a", "a", listOf(0.0, 390.0).map { map.place(PlanePoint(it, 300.0)) })

    private fun show(detail: LineDetail = LineDetail.Near, isHeld: Boolean = true) {
        motion.show(listOf(line), detail) { map.frame }
        rule.setContent {
            CompositionLocalProvider(LocalHoldsMotion provides isHeld, LocalReduceMotion provides false) {
                Box(Modifier.testTag("box").size(390.dp, 600.dp).background(Color.Black)) {
                    ShinkansenWindLayer(motion)
                }
            }
        }
    }

    private fun lit(): Set<Pair<Int, Int>> {
        val pixels = rule.onNodeWithTag("box").captureToImage().toPixelMap()
        return buildSet {
            for (x in 0 until pixels.width) {
                for (y in 0 until pixels.height) if (pixels[x, y] != Color.Black) add(x to y)
            }
        }
    }

    @Test
    fun theLightRunsBesideTheLineAndStopsUnderAMark() {
        show()
        val free = lit()
        val rows = free.map { it.second }
        assertTrue(free.isNotEmpty())
        assertEquals(ShinkansenWind.OFFSET, abs(rows.average() + 0.5 - 300), 1.0)
        val (x, y) = free.minBy { it.first }
        motion.cover(listOf(MapCover.circle(map.place(PlanePoint(x.toDouble(), y.toDouble())), 12.0)))
        rule.waitForIdle()
        val covered = lit()
        assertTrue(covered.isNotEmpty())
        assertTrue(covered.none { abs(it.first - x) < 10 })
    }

    @Test
    fun aDragCarriesTheLightWithTheMap() {
        show()
        val before = lit()
        motion.follow(listOf(line)) { SampleMap(center = PlanePoint(878_002.0, 397_000.0)).frame }
        rule.waitForIdle()
        val after = lit()
        val step = motion.drift.apply(PlanePoint(0.0, 0.0)).x.roundToInt()
        val moved = before.filter { it.first in 60..330 }.map { (x, y) -> x + step to y }
        assertEquals(-20, step)
        assertTrue(moved.count { it in after } > moved.size * 0.9)
        assertTrue(before.count { it in after } < before.size * 0.9)
    }

    @Test
    fun theLightMovesAlongTheLine() {
        rule.mainClock.autoAdvance = false
        show(isHeld = false)
        rule.mainClock.advanceTimeBy(100)
        val before = lit()
        rule.mainClock.advanceTimeBy(300)
        assertNotEquals(before, lit())
    }

    @Test
    fun farAwayThereIsNoLight() {
        show(LineDetail.Overview)
        assertEquals(emptySet<Pair<Int, Int>>(), lit())
    }
}

package net.sakurabit.japanstationmap.core.design

import android.app.Application
import android.provider.Settings
import androidx.activity.ComponentActivity
import androidx.compose.animation.core.SpringSpec
import androidx.compose.animation.core.TweenSpec
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.test.junit4.v2.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.unit.dp
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import net.sakurabit.japanstationmap.core.data.Loadable
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.annotation.Config

@RunWith(AndroidJUnit4::class)
@Config(sdk = [36], qualifiers = "en-rUS-w375dp-h812dp-480dpi")
class MotionTest {
    @get:Rule
    val rule = createAndroidComposeRule<ComponentActivity>()

    private var progress: (() -> Float)? = null

    @Composable
    private fun Probe() {
        progress = LocalLoopProgress.current
        Box(Modifier.size(10.dp))
    }

    private fun show(isStill: Boolean = false, content: @Composable () -> Unit) {
        rule.mainClock.autoAdvance = false
        rule.setContent { CompositionLocalProvider(LocalReduceMotion provides isStill, content = content) }
        rule.mainClock.advanceTimeByFrame()
    }

    @Test
    fun aSpringHasTheResponseAndBounceOfTheIphone() {
        val screen = Motion.screen<Float>() as SpringSpec<Float>
        assertEquals(0.88f, screen.dampingRatio, 1e-4f)
        assertEquals(194.955f, screen.stiffness, 1e-2f)
        val slide = Motion.slide<Float>() as SpringSpec<Float>
        assertEquals(1f, slide.dampingRatio, 0f)
    }

    @Test
    fun reducedMotionTurnsASpringIntoAFade() {
        val calm = Motion.respecting(reduceMotion = true, animation = Motion.screen<Float>()) as TweenSpec<Float>
        assertEquals(250, calm.durationMillis)
        assertTrue(Motion.respecting(reduceMotion = false, animation = Motion.screen<Float>()) is SpringSpec)
    }

    @Test
    fun sectionsAppearOneAfterTheOther() {
        assertEquals(listOf(0L, 0L, 50L, 150L), listOf(-1, 0, 1, 3).map { Motion.staggerMillis(it) })
    }

    @Test
    fun aLoopRunsFromStartToEndAndStartsAgain() {
        show { Spinning(isAnimated = true) { Probe() } }
        val seen = mutableListOf<Float>()
        repeat(100) {
            rule.mainClock.advanceTimeByFrame()
            seen += checkNotNull(progress).invoke()
        }
        assertTrue(seen.max() > 0.9f)
        assertTrue(seen.zipWithNext().any { (before, after) -> after < before })
    }

    @Test
    fun aLoopRestsWhenItIsStillOrMotionIsReduced() {
        show { Pulsing(isAnimated = false) { Probe() } }
        assertNull(progress)
    }

    @Test
    fun aLoopRestsWithReducedMotion() {
        show(isStill = true) { Pulsing(isAnimated = true) { Probe() } }
        assertNull(progress)
    }

    @Test
    fun aRevealWaitsForItsTurnAndHappensOnce() {
        lateinit var second: RevealState
        lateinit var ready: RevealState
        show {
            second = rememberReveal(order = 2)
            ready = rememberReveal(isAnimated = false)
            Box(Modifier.reveal(second).size(10.dp))
        }
        assertEquals(1f, ready.shown.value, 0f)
        rule.mainClock.advanceTimeBy(64)
        assertEquals(0f, second.shown.value, 0f)
        rule.mainClock.advanceTimeBy(2_000)
        assertEquals(1f, second.shown.value, 1e-3f)
    }

    @Test
    fun aPageShowsItsShapeThenItsContent() {
        var state by mutableStateOf<Loadable<String>>(Loadable.Loading)
        show {
            LoadingView(state, placeholder = { SkeletonResults() }) { JRText(it, JRTextStyle.Body, JRColor.Ink.color) }
        }
        rule.onNodeWithContentDescription("Loading").assertExists()
        state = Loadable.Loaded("Kyoto")
        rule.mainClock.advanceTimeBy(1_000)
        rule.onNodeWithText("Kyoto").assertExists()
        rule.onNodeWithContentDescription("Loading").assertDoesNotExist()
    }

    @Test
    fun aPageThatCannotLoadSaysSo() {
        show {
            Column {
                LoadingView<String>(Loadable.Missing, placeholder = {}) {}
                LoadingView<String>(Loadable.Failed, placeholder = {}) {}
            }
        }
        rule.onNodeWithText("Not found").assertExists()
        rule.onNodeWithText("The station data couldn’t be opened.").assertExists()
    }

    @Test
    fun animationsTurnedOffOnThePhoneCountAsReducedMotion() {
        val resolver = ApplicationProvider.getApplicationContext<Application>().contentResolver
        var isReduced = false
        Settings.Global.putFloat(resolver, Settings.Global.ANIMATOR_DURATION_SCALE, 1f)
        rule.setContent { isReduced = reduceMotion() }
        rule.waitForIdle()
        assertFalse(isReduced)
        Settings.Global.putFloat(resolver, Settings.Global.ANIMATOR_DURATION_SCALE, 0f)
        rule.waitForIdle()
        assertTrue(isReduced)
    }
}

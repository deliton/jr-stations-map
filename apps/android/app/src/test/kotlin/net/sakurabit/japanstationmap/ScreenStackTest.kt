package net.sakurabit.japanstationmap

import androidx.activity.ComponentActivity
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.text.BasicText
import androidx.compose.runtime.DisposableEffect
import androidx.compose.ui.Modifier
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.getUnclippedBoundsInRoot
import androidx.compose.ui.test.junit4.v2.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.onRoot
import androidx.compose.ui.test.performClick
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.width
import androidx.test.ext.junit.runners.AndroidJUnit4
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.annotation.Config

@RunWith(AndroidJUnit4::class)
@Config(sdk = [36], qualifiers = "w375dp-h812dp-xxhdpi")
class ScreenStackTest {
    @get:Rule
    val compose = createAndroidComposeRule<ComponentActivity>()

    private val router = Router()
    private val alive = mutableListOf<String>()
    private var covered = false
    private var taps = 0

    private fun show() = compose.setContent {
        ScreenStack(
            router = router,
            home = { isCovered ->
                covered = isCovered
                Box(Modifier.fillMaxSize().clickable { taps += 1 }) { BasicText("home") }
            },
            screen = { entry ->
                DisposableEffect(entry) {
                    alive += entry.route.path
                    onDispose { alive -= entry.route.path }
                }
                Box(Modifier.fillMaxSize()) { BasicText(entry.route.path) }
            }
        )
    }

    private fun left(text: String) = compose.onNodeWithText(text).getUnclippedBoundsInRoot().left

    @Test
    fun aScreenSlidesInFromTheRightAndCoversTheMap() {
        show()
        compose.mainClock.autoAdvance = false
        compose.runOnUiThread { router.open(Route.Credits) }
        compose.waitForIdle()
        repeat(FRAMES) { compose.mainClock.advanceTimeByFrame() }
        val early = left("credits")
        assertTrue("$early", early > 0.dp && early < compose.onRoot().getUnclippedBoundsInRoot().width)
        assertEquals(false, covered)
        compose.mainClock.autoAdvance = true
        compose.waitForIdle()
        assertEquals(0.dp, left("credits"))
        assertEquals(true, covered)
        compose.onNodeWithText("home").assertDoesNotExist()
    }

    @Test
    fun aCoveredMapGetsNoTouches() {
        show()
        compose.onNodeWithText("home").performClick()
        assertEquals(1, taps)
        compose.runOnUiThread { router.open(Route.Credits) }
        compose.onNodeWithText("credits").performClick()
        assertEquals(1, taps)
    }

    @Test
    fun screensUnderTheTopStayAliveAndLeaveWhenPopped() {
        show()
        compose.runOnUiThread { router.open(Route.Station("a")) }
        compose.waitForIdle()
        compose.runOnUiThread { router.open(Route.Line("b")) }
        compose.waitForIdle()
        assertEquals(listOf("station/a", "line/b"), alive)
        compose.runOnUiThread { compose.activity.onBackPressedDispatcher.onBackPressed() }
        compose.waitForIdle()
        assertEquals(listOf("station/a"), alive)
        compose.onNodeWithText("station/a").assertIsDisplayed()
        compose.runOnUiThread { router.home() }
        compose.waitForIdle()
        assertEquals(emptyList<String>(), alive)
        compose.onNodeWithText("home").assertIsDisplayed()
        assertEquals(false, covered)
    }

    private companion object {
        const val FRAMES = 6
    }
}

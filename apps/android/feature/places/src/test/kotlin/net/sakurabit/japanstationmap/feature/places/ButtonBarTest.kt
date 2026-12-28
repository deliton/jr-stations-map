package net.sakurabit.japanstationmap.feature.places

import android.graphics.Insets
import android.view.WindowInsets
import androidx.activity.ComponentActivity
import androidx.compose.foundation.layout.Box
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.toPixelMap
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.test.captureToImage
import androidx.compose.ui.test.junit4.v2.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.unit.Density
import androidx.core.view.WindowCompat
import androidx.test.ext.junit.runners.AndroidJUnit4
import net.sakurabit.japanstationmap.core.design.JRColor
import net.sakurabit.japanstationmap.core.design.JRTextScale
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode

@RunWith(AndroidJUnit4::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
@Config(sdk = [36], qualifiers = "en-rUS-w375dp-h812dp-480dpi")
class ButtonBarTest {
    @get:Rule
    val rule = createAndroidComposeRule<ComponentActivity>()

    private fun colorsBehindTheButtons(buttons: Int): Set<Color> {
        val activity = rule.activity
        val density = activity.resources.displayMetrics.density.toInt()
        activity.runOnUiThread { WindowCompat.enableEdgeToEdge(activity.window) }
        rule.setContent {
            val large = Density(LocalDensity.current.density, JRTextScale.ACCESSIBILITY_3)
            CompositionLocalProvider(LocalDensity provides large) {
                Box(Modifier.testTag("page")) { LocationPermissionScreen(onContinue = {}, isAnimated = false) }
            }
        }
        val insets = WindowInsets.Builder()
            .setInsets(WindowInsets.Type.navigationBars(), Insets.of(0, 0, 0, BAR * density))
            .setInsets(WindowInsets.Type.tappableElement(), Insets.of(0, 0, 0, buttons * density))
            .build()
        activity.runOnUiThread { activity.window.decorView.dispatchApplyWindowInsets(insets) }
        rule.waitForIdle()
        val pixels = rule.onNodeWithTag("page").captureToImage().toPixelMap()
        val bar = pixels.height - BAR * density until pixels.height
        return bar.flatMap { y -> (0 until pixels.width).map { pixels[it, y] } }.toSet()
    }

    @Test
    fun theLargeTextOfTheFirstQuestionStopsAboveTheButtons() {
        assertEquals(setOf(Color(JRColor.InkSurface.light)), colorsBehindTheButtons(buttons = BAR))
    }

    @Test
    fun theLargeTextOfTheFirstQuestionRunsToTheEdgeWithoutButtons() {
        assertTrue(colorsBehindTheButtons(buttons = 0).size > 1)
    }

    private companion object {
        const val BAR = 48
    }
}

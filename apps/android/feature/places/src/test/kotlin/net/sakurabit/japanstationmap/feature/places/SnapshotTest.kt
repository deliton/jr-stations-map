package net.sakurabit.japanstationmap.feature.places

import android.graphics.Insets
import android.view.WindowInsets
import androidx.activity.ComponentActivity
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.test.junit4.AndroidComposeTestRule
import androidx.compose.ui.test.junit4.v2.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.core.view.WindowCompat
import androidx.test.ext.junit.rules.ActivityScenarioRule
import com.github.takahirom.roborazzi.captureRoboImage
import net.sakurabit.japanstationmap.core.design.JRColor
import net.sakurabit.japanstationmap.core.design.JRTextScale
import net.sakurabit.japanstationmap.core.design.LocalDarkMode
import net.sakurabit.japanstationmap.core.design.LocalHoldsMotion
import net.sakurabit.japanstationmap.core.design.Space
import org.junit.Rule
import org.robolectric.RuntimeEnvironment

abstract class SnapshotTest {
    @get:Rule
    val compose: AndroidComposeTestRule<ActivityScenarioRule<ComponentActivity>, ComponentActivity> =
        createAndroidComposeRule<ComponentActivity>()

    protected fun page(name: String, fontScale: Float = JRTextScale.MEDIUM, content: @Composable () -> Unit) {
        draw(name, fontScale) { Box(Modifier.fillMaxSize().testTag(SHOT)) { content() } }
    }

    protected fun fitting(name: String, content: @Composable () -> Unit) {
        draw(name, fontScale = 1f) { Column(Modifier.fillMaxWidth().testTag(SHOT)) { content() } }
    }

    protected fun pair(
        name: String,
        ground: JRColor = JRColor.BgPage,
        inset: Dp = Space.pt16,
        content: @Composable () -> Unit
    ) {
        fitting(name) {
            for (isDark in listOf(false, true)) {
                CompositionLocalProvider(LocalDarkMode provides isDark) {
                    Box(Modifier.fillMaxWidth().background(ground.color).padding(inset)) { content() }
                }
            }
        }
    }

    protected fun japanese() = RuntimeEnvironment.setQualifiers("+ja-rJP")

    private fun draw(name: String, fontScale: Float, content: @Composable () -> Unit) {
        val activity = compose.activity
        activity.runOnUiThread { WindowCompat.enableEdgeToEdge(activity.window) }
        compose.setContent {
            val density = Density(LocalDensity.current.density, fontScale)
            CompositionLocalProvider(LocalDensity provides density, LocalHoldsMotion provides true, content = content)
        }
        activity.runOnUiThread { activity.window.decorView.dispatchApplyWindowInsets(phoneInsets()) }
        compose.waitForIdle()
        compose.onNodeWithTag(SHOT).captureRoboImage("src/test/snapshots/$name.png")
    }

    private fun phoneInsets(): WindowInsets {
        val density = compose.activity.resources.displayMetrics.density
        return WindowInsets.Builder()
            .setInsets(WindowInsets.Type.statusBars(), Insets.of(0, (STATUS_BAR * density).toInt(), 0, 0))
            .setInsets(WindowInsets.Type.navigationBars(), Insets.of(0, 0, 0, (HOME_BAR * density).toInt()))
            .build()
    }

    private companion object {
        const val SHOT = "shot"
        const val STATUS_BAR = 54
        const val HOME_BAR = 34
    }
}

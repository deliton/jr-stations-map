package net.sakurabit.japanstationmap

import android.graphics.Insets
import android.view.WindowInsets
import androidx.activity.ComponentActivity
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.requiredSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.v2.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.unit.dp
import androidx.core.view.WindowCompat
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.github.takahirom.roborazzi.captureRoboImage
import net.sakurabit.japanstationmap.core.data.HistorySample
import net.sakurabit.japanstationmap.core.data.StationSample
import net.sakurabit.japanstationmap.core.design.JRTextScale
import net.sakurabit.japanstationmap.core.design.LocalFontScale
import net.sakurabit.japanstationmap.feature.places.ExploreSample
import net.sakurabit.japanstationmap.feature.station.StationActions
import net.sakurabit.japanstationmap.feature.station.StationContent
import net.sakurabit.japanstationmap.feature.station.StationJourney
import net.sakurabit.japanstationmap.feature.station.StationJourneyView
import net.sakurabit.japanstationmap.feature.station.StationSection
import net.sakurabit.japanstationmap.feature.station.StationSlots
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.annotation.Config

@RunWith(AndroidJUnit4::class)
@Config(sdk = [36], qualifiers = "w375dp-h812dp-xxhdpi")
class AppSnapshotTest {
    @get:Rule
    val compose = createAndroidComposeRule<ComponentActivity>()

    @Composable
    private fun Phone(content: @Composable () -> Unit) {
        CompositionLocalProvider(LocalFontScale provides JRTextScale.MEDIUM) {
            Box(Modifier.requiredSize(width = 375.dp, height = 812.dp).testTag("phone")) { content() }
        }
    }

    private fun phoneInsets(): WindowInsets {
        val density = compose.activity.resources.displayMetrics.density.toInt()
        return WindowInsets.Builder()
            .setInsets(WindowInsets.Type.statusBars(), Insets.of(0, STATUS_BAR * density, 0, 0))
            .setInsets(WindowInsets.Type.navigationBars(), Insets.of(0, 0, 0, HOME_BAR * density))
            .build()
    }

    @Test
    fun splash() {
        val activity = compose.activity
        activity.runOnUiThread { WindowCompat.enableEdgeToEdge(activity.window) }
        compose.setContent { Phone { SplashScreen(isAnimated = false) } }
        activity.runOnUiThread { activity.window.decorView.dispatchApplyWindowInsets(phoneInsets()) }
        compose.waitForIdle()
        compose.onNodeWithTag("phone").captureRoboImage("src/test/snapshots/Splash-Drawn.png")
    }

    @Test
    fun stationExplore() {
        val content = StationContent(
            detail = StationSample.kyoto,
            lines = emptyList(),
            fact = null,
            history = HistorySample.kyoto,
            places = ExploreSample.kyoto
        )
        compose.setContent {
            Phone {
                val scope = rememberCoroutineScope()
                val journey = remember { StationJourney(content, scope, StationSection.Explore) { null } }
                val slots = StationSlots(stationExplore, StationActions.none, topInset = 54.dp, showsMap = false)
                StationJourneyView(journey, slots, isAnimated = false)
            }
        }
        compose.onNodeWithTag("phone").captureRoboImage("src/test/snapshots/Station-Explore.png")
    }

    @Test
    @Config(qualifiers = "+ja")
    fun theSplashSpeaksJapanese() {
        compose.setContent { SplashScreen(isAnimated = false) }
        compose.onNodeWithText("駅と歴史と、まちの物語").assertIsDisplayed()
    }

    private companion object {
        const val STATUS_BAR = 54
        const val HOME_BAR = 34
    }
}

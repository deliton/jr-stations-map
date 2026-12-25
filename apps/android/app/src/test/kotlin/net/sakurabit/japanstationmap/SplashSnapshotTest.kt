package net.sakurabit.japanstationmap

import androidx.activity.ComponentActivity
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.requiredSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.v2.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.unit.dp
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.github.takahirom.roborazzi.captureRoboImage
import net.sakurabit.japanstationmap.core.design.JRTextScale
import net.sakurabit.japanstationmap.core.design.LocalFontScale
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.annotation.Config

@RunWith(AndroidJUnit4::class)
@Config(sdk = [36], qualifiers = "w375dp-h812dp-xxhdpi")
class SplashSnapshotTest {
    @get:Rule
    val compose = createAndroidComposeRule<ComponentActivity>()

    @Composable
    private fun Phone(content: @Composable () -> Unit) {
        CompositionLocalProvider(LocalFontScale provides JRTextScale.MEDIUM) {
            Box(Modifier.requiredSize(width = 375.dp, height = 812.dp).testTag("phone")) { content() }
        }
    }

    @Test
    fun splash() {
        compose.setContent { Phone { SplashScreen(isAnimated = false) } }
        compose.onNodeWithTag("phone").captureRoboImage("src/test/snapshots/Splash-Drawn.png")
    }

    @Test
    @Config(qualifiers = "+ja")
    fun theSplashSpeaksJapanese() {
        compose.setContent { SplashScreen(isAnimated = false) }
        compose.onNodeWithText("駅と歴史と、まちの物語").assertIsDisplayed()
    }
}

package net.sakurabit.japanstationmap.feature.station

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.requiredSize
import androidx.compose.foundation.layout.requiredWidth
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.test.junit4.ComposeContentTestRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import com.github.takahirom.roborazzi.captureRoboImage
import net.sakurabit.japanstationmap.core.design.JRColor
import net.sakurabit.japanstationmap.core.design.LocalDarkMode
import net.sakurabit.japanstationmap.core.design.Space

object Snapshots {
    const val TALL_WINDOW = "w375dp-h3000dp-xxhdpi"
    const val TALL_WINDOW_IN_JAPANESE = "ja-w375dp-h3000dp-xxhdpi"
    val topInset = 54.dp
    private const val TAG = "snapshot"

    fun save(compose: ComposeContentTestRule, name: String, content: @Composable () -> Unit) {
        compose.setContent { Box(Modifier.testTag(TAG)) { content() } }
        compose.onNodeWithTag(TAG).captureRoboImage("src/test/snapshots/$name.png")
    }

    fun savePage(compose: ComposeContentTestRule, name: String, content: @Composable () -> Unit) {
        save(compose, name) { Box(Modifier.requiredSize(width = 375.dp, height = 812.dp)) { content() } }
    }

    fun savePair(
        compose: ComposeContentTestRule,
        name: String,
        ground: JRColor = JRColor.BgPage,
        inset: Dp = Space.pt16,
        content: @Composable () -> Unit
    ) {
        save(compose, name) {
            Column(Modifier.requiredWidth(375.dp)) {
                for (isDark in listOf(false, true)) {
                    CompositionLocalProvider(LocalDarkMode provides isDark) {
                        Box(Modifier.fillMaxWidth().background(ground.color).padding(inset)) { content() }
                    }
                }
            }
        }
    }
}

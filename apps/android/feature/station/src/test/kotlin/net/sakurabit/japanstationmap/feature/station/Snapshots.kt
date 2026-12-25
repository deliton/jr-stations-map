package net.sakurabit.japanstationmap.feature.station

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.requiredSize
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.test.junit4.ComposeContentTestRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import com.github.takahirom.roborazzi.captureRoboImage
import net.sakurabit.japanstationmap.core.design.PreviewGround
import net.sakurabit.japanstationmap.core.design.PreviewPair
import net.sakurabit.japanstationmap.core.design.Space

object Snapshots {
    const val TALL_WINDOW = "w375dp-h3000dp-xxhdpi"
    const val TALL_WINDOW_IN_JAPANESE = "ja-w375dp-h3000dp-xxhdpi"
    val topInset = 54.dp
    private const val TAG = "snapshot"

    fun save(compose: ComposeContentTestRule, name: String, content: @Composable () -> Unit) {
        compose.setContent { Box(Modifier.testTag(TAG)) { content() } }
        compose.onNodeWithTag(TAG).captureRoboImage("src/test/snapshots/$name.1.png")
    }

    fun savePage(compose: ComposeContentTestRule, name: String, content: @Composable () -> Unit) {
        save(compose, name) { Box(Modifier.requiredSize(width = 375.dp, height = 812.dp)) { content() } }
    }

    fun savePair(
        compose: ComposeContentTestRule,
        name: String,
        ground: PreviewGround = PreviewGround.Page,
        inset: Dp = Space.pt16,
        content: @Composable () -> Unit
    ) {
        save(compose, name) { PreviewPair(ground = ground, inset = inset, content = content) }
    }
}

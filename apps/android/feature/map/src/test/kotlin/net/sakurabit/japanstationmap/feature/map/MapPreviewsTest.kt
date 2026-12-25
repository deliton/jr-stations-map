package net.sakurabit.japanstationmap.feature.map

import androidx.compose.foundation.layout.Box
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.test.junit4.v2.createComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.github.takahirom.roborazzi.captureRoboImage
import net.sakurabit.japanstationmap.core.design.JRPreview
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.ErrorCollector
import org.junit.runner.RunWith
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode

@RunWith(AndroidJUnit4::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
@Config(sdk = [36], qualifiers = "en-rUS-w375dp-h4000dp-480dpi")
class MapPreviewsTest {
    @get:Rule
    val screen = createComposeRule()

    @get:Rule
    val errors = ErrorCollector()

    private fun compare(previews: List<JRPreview>) {
        assertTrue(previews.isNotEmpty())
        var shown by mutableStateOf(previews.first())
        screen.setContent { key(shown.name) { Box(Modifier.testTag(TAG)) { shown.content() } } }
        for (preview in previews) {
            shown = preview
            screen.waitForIdle()
            errors.checkSucceeds { screen.onNodeWithTag(TAG).captureRoboImage("$FOLDER/${preview.fileName}") }
        }
    }

    @Test
    fun inEnglish() = compare(MapPreviews.all.filterNot { it.isJapanese })

    @Test
    @Config(qualifiers = "+ja-rJP")
    fun inJapanese() = compare(MapPreviews.all.filter { it.isJapanese })

    private companion object {
        const val TAG = "preview"
        const val FOLDER = "src/test/snapshots"
    }
}

package net.sakurabit.japanstationmap.core.design

import androidx.activity.ComponentActivity
import androidx.compose.foundation.layout.Box
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.test.junit4.v2.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithTag
import com.github.takahirom.roborazzi.captureRoboImage
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.ParameterizedRobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode

@RunWith(ParameterizedRobolectricTestRunner::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
@Config(sdk = [36], qualifiers = "en-rUS-w375dp-h4000dp-480dpi")
class PreviewTests(name: String) {
    private val preview = DesignPreviews.all.first { it.name == name }

    init {
        if (preview.isJapanese) RuntimeEnvironment.setQualifiers("+ja-rJP")
    }

    @get:Rule
    val rule = createAndroidComposeRule<ComponentActivity>()

    @Test
    fun looksLikeItsReference() {
        rule.setContent { Box(Modifier.testTag("preview")) { preview.content() } }
        rule.onNodeWithTag("preview").captureRoboImage("src/test/snapshots/${preview.fileName}")
    }

    companion object {
        @JvmStatic
        @ParameterizedRobolectricTestRunner.Parameters(name = "{0}")
        fun names(): List<Array<Any>> = DesignPreviews.all.map { arrayOf<Any>(it.name) }
    }
}

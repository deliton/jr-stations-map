package net.sakurabit.japanstationmap.feature.map

import android.graphics.Bitmap
import androidx.activity.ComponentActivity
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.test.captureToImage
import androidx.compose.ui.test.junit4.v2.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.unit.dp
import androidx.test.ext.junit.runners.AndroidJUnit4
import net.sakurabit.japanstationmap.core.design.JRColor
import net.sakurabit.japanstationmap.core.design.LocalHoldsMotion
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode

@RunWith(AndroidJUnit4::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
@Config(sdk = [36], qualifiers = "en-rUS-w393dp-h852dp-xxhdpi")
class StampPressTest {
    @get:Rule
    val rule = createAndroidComposeRule<ComponentActivity>()
    private val pin = PinStamp.of(MapSamples.toji, selectedId = null)
    private val hub = MapSamples.hub(3)

    private fun picture(): ImageBitmap = rule.onNodeWithTag("box").captureToImage()

    private fun show(content: @Composable () -> Unit) {
        rule.setContent {
            CompositionLocalProvider(LocalHoldsMotion provides true) {
                Box(Modifier.testTag("box").size(393.dp, 400.dp)) { content() }
            }
        }
        rule.waitForIdle()
    }

    @Test
    fun everyWantedStampIsPressedInItsOwnSize() {
        val sheet = StampSheet()
        sheet.want(setOf(pin, hub, UserStamp), ink = "light")
        show { StampPress(sheet) }
        repeat(3) {
            picture()
            rule.waitForIdle()
        }
        assertTrue(sheet.missing.isEmpty())
        for ((stamp, bitmap) in sheet.pressed) {
            assertEquals(stamp.size.width * 3, bitmap.width.toDouble(), 1.0)
            assertEquals(stamp.size.height * 3, bitmap.height.toDouble(), 1.0)
        }
        assertEquals(JRColor.OnColored.argb(isDark = false), middle(checkNotNull(sheet.pressed[UserStamp])) or OPAQUE)
    }

    private fun middle(bitmap: Bitmap): Int = bitmap.getPixel(bitmap.width / 2, bitmap.height / 2)

    @Test
    fun anotherInkPressesTheStampsAgainAndAFullSheetKeepsOnlyTheWantedOnes() {
        val sheet = StampSheet()
        val dot = Bitmap.createBitmap(1, 1, Bitmap.Config.ARGB_8888)
        sheet.want(setOf(pin), ink = "light")
        sheet.press(pin, dot)
        assertEquals(emptySet<Stamp>(), sheet.missing)
        sheet.want(setOf(pin), ink = "dark")
        assertEquals(setOf<Stamp>(pin), sheet.missing)
        for (size in 0..60) sheet.press(TagStamp(size.toDouble(), TagSide.entries.first()), dot)
        sheet.press(pin, dot)
        sheet.want(setOf(pin), ink = "dark")
        assertEquals(setOf<Stamp>(pin), sheet.pressed.keys)
    }

    private companion object {
        const val OPAQUE = 0xFF shl 24
    }
}

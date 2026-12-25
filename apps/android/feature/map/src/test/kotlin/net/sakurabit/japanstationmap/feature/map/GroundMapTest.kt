package net.sakurabit.japanstationmap.feature.map

import android.graphics.Bitmap
import android.graphics.Color
import androidx.activity.ComponentActivity
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.test.captureToImage
import androidx.compose.ui.test.junit4.v2.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.unit.dp
import androidx.test.ext.junit.runners.AndroidJUnit4
import kotlinx.coroutines.runBlocking
import net.sakurabit.japanstationmap.core.data.PhotoRetry
import net.sakurabit.japanstationmap.core.design.LocalDarkMode
import net.sakurabit.japanstationmap.core.design.LocalPhotoRetry
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode

@RunWith(AndroidJUnit4::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
@Config(
    sdk = [36],
    qualifiers = "en-rUS-w393dp-h852dp-xxhdpi",
    shadows = [ClosedCamera::class],
    instrumentedPackages = ["org.maplibre.android"]
)
class GroundMapTest {
    @get:Rule
    val rule = createAndroidComposeRule<ComponentActivity>()
    private val shot = GroundShot(MapFixtures.kyotoCentre, 13.0, 200, 100, 3f, isDark = false, isJapanese = true)

    private fun color(): Int {
        val picture = rule.onNodeWithTag("box").captureToImage()
        val pixels = IntArray(1)
        picture.readPixels(pixels, picture.width / 2, picture.height / 2, 1, 1)
        return pixels.single()
    }

    @Test
    fun thePictureTakesThePlaceOfTheBackground() {
        val red = Bitmap.createBitmap(4, 4, Bitmap.Config.ARGB_8888).apply { eraseColor(Color.RED) }
        val asked = mutableListOf<GroundShot>()
        rule.setContent {
            Box(Modifier.testTag("box").size(200.dp, 100.dp)) {
                GroundPicture(shot, Modifier.size(200.dp, 100.dp)) {
                    asked += it
                    red.asImageBitmap()
                }
            }
        }
        rule.waitForIdle()
        assertEquals(listOf(shot), asked)
        assertEquals(Color.RED, color())
    }

    @Test
    fun aPictureThatFailedIsTakenAgainWhenTheConnectionIsBack() {
        val red = Bitmap.createBitmap(4, 4, Bitmap.Config.ARGB_8888).apply { eraseColor(Color.RED) }
        val retry = PhotoRetry()
        var asked = 0
        rule.setContent {
            CompositionLocalProvider(LocalPhotoRetry provides retry) {
                Box(Modifier.testTag("box").size(200.dp, 100.dp)) {
                    GroundPicture(shot, Modifier.size(200.dp, 100.dp)) {
                        asked += 1
                        red.asImageBitmap().takeIf { asked > 1 }
                    }
                }
            }
        }
        rule.waitForIdle()
        assertNotEquals(Color.RED, color())
        retry.again()
        rule.waitForIdle()
        assertEquals(Color.RED, color())
        retry.again()
        rule.waitForIdle()
        assertEquals(2, asked)
    }

    @Test
    fun withoutAnAnswerTheLandStaysEmpty() {
        var isDark by mutableStateOf(false)
        ClosedCamera.starts = 0
        rule.activity.vulkan(isThere = true)
        rule.setContent {
            CompositionLocalProvider(LocalDarkMode provides isDark) {
                GroundMap(MapFixtures.kyotoCentre, 13.0, Modifier.testTag("box").size(200.dp, 100.dp))
            }
        }
        until { ClosedCamera.starts == 1 }
        assertEquals(0xFFFAFAF2.toInt(), color())
        isDark = true
        until { ClosedCamera.starts == 2 }
        assertEquals(0xFF2B2D31.toInt(), color())
    }

    private fun until(isDone: () -> Boolean) {
        repeat(500) {
            rule.waitForIdle()
            if (isDone()) return
            Thread.sleep(10)
        }
        throw AssertionError("nothing came")
    }

    @Test
    fun aPhoneThatCannotDrawTheMapIsAskedForNoPicture() {
        ClosedCamera.starts = 0
        rule.activity.vulkan(isThere = false)
        assertNull(runBlocking { GroundCamera.shoot(rule.activity, shot) })
        assertEquals(0, ClosedCamera.starts)
    }

    @Test
    fun theCameraTakesTheAskedPieceWithoutLogoOrCredit() {
        val options = GroundCamera.options(shot, "{}")
        assertEquals(200, options.width)
        assertEquals(100, options.height)
        assertEquals(3f, options.pixelRatio)
        assertEquals(13.0, checkNotNull(options.cameraPosition).zoom, 0.0)
        assertFalse(options.showLogo)
        assertFalse(options.showAttribution)
        assertTrue(shot.copy(width = 0).isEmpty)
    }
}

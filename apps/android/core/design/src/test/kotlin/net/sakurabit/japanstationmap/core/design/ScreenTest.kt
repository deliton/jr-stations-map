package net.sakurabit.japanstationmap.core.design

import android.graphics.Bitmap
import android.graphics.Insets
import android.view.WindowInsets as PhoneInsets
import androidx.activity.ComponentActivity
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.toPixelMap
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.test.captureToImage
import androidx.compose.ui.test.getUnclippedBoundsInRoot
import androidx.compose.ui.test.junit4.v2.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onRoot
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performSemanticsAction
import androidx.compose.ui.test.performTouchInput
import androidx.compose.ui.test.swipeLeft
import androidx.compose.ui.text.TextLayoutResult
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.dp
import androidx.core.view.WindowCompat
import androidx.test.ext.junit.runners.AndroidJUnit4
import java.io.ByteArrayOutputStream
import java.io.IOException
import net.sakurabit.japanstationmap.core.data.Loadable
import net.sakurabit.japanstationmap.core.data.PhotoRetry
import net.sakurabit.japanstationmap.core.data.PhotoStore
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import org.junit.runner.RunWith
import org.robolectric.RuntimeEnvironment
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode

@RunWith(AndroidJUnit4::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
@Config(sdk = [36], qualifiers = "en-rUS-w375dp-h812dp-480dpi")
class ScreenTest {
    @get:Rule
    val rule = createAndroidComposeRule<ComponentActivity>()

    @get:Rule
    val folder = TemporaryFolder()

    private val red =
        ByteArrayOutputStream().use { stream ->
            val picture = Bitmap.createBitmap(8, 8, Bitmap.Config.ARGB_8888)
            picture.eraseColor(android.graphics.Color.RED)
            picture.compress(Bitmap.CompressFormat.PNG, 100, stream)
            stream.toByteArray()
        }

    private val fallback = PhotoFallback(JRIcons.Temple, 20.dp)

    private fun centre(): Color {
        val pixels = rule.onNodeWithTag("photo").captureToImage().toPixelMap()
        return pixels[pixels.width / 2, pixels.height / 4]
    }

    private fun showPhoto(
        store: PhotoStore,
        retry: PhotoRetry,
        content: @Composable () -> Unit = {
            CachedPhoto(CreditSamples.photo, fallback, Modifier.size(100.dp))
        }
    ) {
        rule.setContent {
            CompositionLocalProvider(
                LocalPhotoStore provides store,
                LocalPhotoRetry provides retry,
                content = content
            )
        }
    }

    @Test
    fun aPhotoAppearsAndAFailedOneComesBackOnRetry() {
        var isOnline = false
        val asked = mutableListOf<String>()
        val store =
            PhotoStore(folder.root) { url ->
                asked += url
                if (isOnline) red else throw IOException("offline")
            }
        val retry = PhotoRetry()
        showPhoto(store, retry)
        rule.waitUntil(5_000) { asked.size == 1 }
        rule.waitForIdle()
        assertFalse(centre() == Color.Red)
        isOnline = true
        retry.again()
        rule.waitUntil(5_000) { centre() == Color.Red }
        assertEquals(listOf(CreditSamples.photo.url, CreditSamples.photo.url), asked)
    }

    @Test
    fun photosTurnLikePages() {
        val photos = (1..3).map { CreditSamples.photo.copy(id = "$it", url = "https://photos.test/$it.jpg") }
        var selection by mutableIntStateOf(0)
        showPhoto(PhotoStore(folder.root) { red }, PhotoRetry()) {
            Box(Modifier.size(300.dp, 200.dp)) { PhotoPages(photos, selection, { selection = it }, JRIcons.Temple) }
        }
        rule.onRoot().performTouchInput { swipeLeft(startX = 280.dp.toPx(), endX = 20.dp.toPx()) }
        rule.waitForIdle()
        assertEquals(1, selection)
    }

    @Test
    fun aDarkHeaderAsksForALightClockWhileItIsOnScreen() {
        var isDark by mutableStateOf(false)
        var wentBack = 0
        rule.setContent {
            CompositionLocalProvider(LocalDarkMode provides false) {
                ScreenChrome({ wentBack += 1 }, isDark = isDark) { Box(Modifier.size(200.dp)) }
            }
        }
        val window = rule.activity.window
        val bars = WindowCompat.getInsetsController(window, window.decorView)
        rule.runOnIdle { bars.isAppearanceLightStatusBars = true }
        isDark = true
        rule.runOnIdle { assertFalse(bars.isAppearanceLightStatusBars) }
        isDark = false
        rule.runOnIdle { assertTrue(bars.isAppearanceLightStatusBars) }
        rule.onNodeWithTag("screen.back").performClick()
        assertEquals(1, wentBack)
    }

    @Test
    fun theClockStaysLightWhenOneDarkScreenFollowsAnother() {
        var hasFirst by mutableStateOf(true)
        var hasSecond by mutableStateOf(false)
        rule.setContent {
            CompositionLocalProvider(LocalDarkMode provides false) {
                if (hasFirst) LightStatusBar()
                if (hasSecond) LightStatusBar()
            }
        }
        val window = rule.activity.window
        val bars = WindowCompat.getInsetsController(window, window.decorView)
        hasSecond = true
        rule.waitForIdle()
        hasFirst = false
        rule.runOnIdle { assertFalse(bars.isAppearanceLightStatusBars) }
        hasSecond = false
        rule.runOnIdle { assertTrue(bars.isAppearanceLightStatusBars) }
    }

    @Test
    fun theBackButtonStandsBelowACutoutTallerThanTheClock() {
        val activity = rule.activity
        activity.runOnUiThread { WindowCompat.enableEdgeToEdge(activity.window) }
        rule.setContent { ScreenChrome({}) { Box(Modifier.size(200.dp)) } }
        val density = activity.resources.displayMetrics.density.toInt()
        val insets = PhoneInsets.Builder()
            .setInsets(PhoneInsets.Type.statusBars(), Insets.of(0, 24 * density, 0, 0))
            .setInsets(PhoneInsets.Type.displayCutout(), Insets.of(0, 50 * density, 0, 0))
            .build()
        activity.runOnUiThread { activity.window.decorView.dispatchApplyWindowInsets(insets) }
        rule.waitForIdle()
        assertEquals(50f, rule.onNodeWithTag("screen.back").getUnclippedBoundsInRoot().top.value, 0.5f)
    }

    private fun edgeOfThePage(isDark: Boolean, buttons: Int): Color {
        val activity = rule.activity
        activity.runOnUiThread { WindowCompat.enableEdgeToEdge(activity.window) }
        rule.setContent {
            CompositionLocalProvider(LocalDarkMode provides isDark) {
                ScreenChrome({}, Modifier.testTag("page")) { Box(Modifier.fillMaxSize().background(Color.Red)) }
            }
        }
        val density = activity.resources.displayMetrics.density.toInt()
        val insets = PhoneInsets.Builder()
            .setInsets(PhoneInsets.Type.navigationBars(), Insets.of(0, 0, 0, 48 * density))
            .setInsets(PhoneInsets.Type.tappableElement(), Insets.of(0, 0, 0, buttons * density))
            .build()
        activity.runOnUiThread { activity.window.decorView.dispatchApplyWindowInsets(insets) }
        rule.waitForIdle()
        val pixels = rule.onNodeWithTag("page").captureToImage().toPixelMap()
        assertEquals(Color.Red, pixels[pixels.width / 2, pixels.height - 49 * density])
        val edge = (1..47).map { pixels[pixels.width / 2, pixels.height - it * density] }.toSet()
        return edge.single()
    }

    @Test
    fun thePageDoesNotRunBehindThePhonesButtons() {
        assertEquals(Color(JRColor.BgPage.light), edgeOfThePage(isDark = false, buttons = 48))
    }

    @Test
    fun theButtonsStandOnTheDarkPageToo() {
        assertEquals(Color(JRColor.BgPage.dark), edgeOfThePage(isDark = true, buttons = 48))
    }

    @Test
    fun thePageRunsToTheEdgeWhenThePhoneHasNoButtons() {
        assertEquals(Color.Red, edgeOfThePage(isDark = false, buttons = 0))
    }

    @Test
    fun linesStandAsCloseWithThePhonesLargeTextAsInTheLargeTextPictures() {
        RuntimeEnvironment.setFontScale(2f)
        rule.setContent {
            Column {
                JRText("one\ntwo\nthree", JRTextStyle.Body, JRColor.Ink.color, Modifier.testTag("phone"))
                CompositionLocalProvider(
                    LocalDensity provides Density(LocalDensity.current.density, fontScale = 1f),
                    LocalFontScale provides 2f
                ) {
                    JRText("one\ntwo\nthree", JRTextStyle.Body, JRColor.Ink.color, Modifier.testTag("picture"))
                }
            }
        }
        val lines = listOf("phone", "picture").map { tag ->
            val found = mutableListOf<TextLayoutResult>()
            rule.onNodeWithTag(tag).performSemanticsAction(SemanticsActions.GetTextLayoutResult) { read ->
                assertTrue(read(found))
            }
            found.single().run { getLineBaseline(2) - getLineBaseline(0) }
        }
        assertEquals(lines[1], lines[0], 1f)
    }

    @Test
    fun aMessageStandsInTheMiddleOfItsPage() {
        rule.setContent {
            Box(Modifier.size(300.dp, 600.dp).testTag("page")) {
                LoadingView(Loadable.Missing, placeholder = {}, modifier = Modifier.fillMaxSize()) { _: String -> }
            }
        }
        val page = rule.onNodeWithTag("page").getUnclippedBoundsInRoot()
        val message = rule.onNodeWithTag("status.message").getUnclippedBoundsInRoot()
        assertEquals((page.bottom - message.bottom).value, (message.top - page.top).value, 0.5f)
        assertTrue(message.top > 100.dp)
    }
}

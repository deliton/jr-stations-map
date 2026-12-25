package net.sakurabit.japanstationmap

import android.accessibilityservice.AccessibilityServiceInfo
import android.view.accessibility.AccessibilityManager
import android.view.accessibility.AccessibilityNodeProvider
import androidx.activity.ComponentActivity
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.graphics.toPixelMap
import androidx.compose.ui.platform.ViewRootForTest
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.captureToImage
import androidx.compose.ui.test.getUnclippedBoundsInRoot
import androidx.compose.ui.test.hasTestTag
import androidx.compose.ui.test.junit4.v2.createAndroidComposeRule
import androidx.compose.ui.test.onAllNodesWithText
import androidx.compose.ui.test.onFirst
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.unit.height
import androidx.test.ext.junit.runners.AndroidJUnit4
import java.io.File
import kotlin.time.Duration
import kotlinx.coroutines.MainScope
import net.sakurabit.japanstationmap.core.data.MemoryStorage
import net.sakurabit.japanstationmap.core.data.PhotoStore
import net.sakurabit.japanstationmap.core.data.StationLibrary
import net.sakurabit.japanstationmap.core.data.StationStore
import net.sakurabit.japanstationmap.core.design.JRColor
import net.sakurabit.japanstationmap.core.design.LocalHoldsMotion
import net.sakurabit.japanstationmap.core.location.LocationModel
import net.sakurabit.japanstationmap.feature.map.StationMapDefaults
import net.sakurabit.japanstationmap.feature.places.DrawnPhoto
import net.sakurabit.japanstationmap.feature.station.StationActions
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import org.junit.runner.RunWith
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode

@RunWith(AndroidJUnit4::class)
@Config(sdk = [36], qualifiers = "w375dp-h812dp-xxhdpi")
class AppScreensTest {
    @get:Rule
    val compose = createAndroidComposeRule<ComponentActivity>()

    @get:Rule
    val folder = TemporaryFolder()

    private val library = StationLibrary(File(checkNotNull(System.getProperty("jr.database"))))

    private fun model(store: StationStore? = library) = AppModel(
        services = AppServices(
            storage = MemoryStorage(),
            photos = PhotoStore(File(folder.root, "photos"), fetch = DrawnPhoto::fetch),
            location = LocationModel(QuietSource, MainScope()),
            open = { AppStores(checkNotNull(store), map = null) }
        ),
        options = LaunchOptions(splashHold = Duration.ZERO),
        warmUpNear = StationMapDefaults.start.center
    )

    private fun show(model: AppModel) = compose.setContent {
        CompositionLocalProvider(LocalHoldsMotion provides true) { RootScreen(model) }
    }

    private fun waitFor(tag: String) {
        compose.waitUntil(WAIT) { compose.onAllNodes(hasTestTag(tag)).fetchSemanticsNodes().isNotEmpty() }
    }

    @Test
    fun aBrokenStartOffersToTryAgain() {
        val model = model(store = null)
        show(model)
        compose.waitUntil(WAIT) { model.phase == AppPhase.Failed }
        compose.onNodeWithText("Try again").performClick()
        compose.waitUntil(WAIT) { model.attempt == 1 && model.phase == AppPhase.Failed }
    }

    @Test
    fun theFirstStartAsksAboutLocation() {
        val model = model()
        show(model)
        waitFor("onboarding.continue")
        compose.onNodeWithTag("onboarding.continue").assertIsDisplayed()
        assertEquals(AppPhase.Onboarding, model.phase)
    }

    @Test
    fun everyRouteShowsItsScreen() {
        val states = ScreenStates(library, MainScope())
        var entry by mutableStateOf(StackEntry(0, Route.Credits))
        compose.setContent {
            CompositionLocalProvider(LocalHoldsMotion provides true) {
                key(entry.key) { RouteScreen(states.of(entry), StationActions.none) }
            }
        }
        waitFor("credits")
        for ((index, page) in pages.withIndex()) {
            entry = StackEntry(index + 1, page.first)
            waitFor(page.second)
        }
    }

    @Test
    @GraphicsMode(GraphicsMode.Mode.NATIVE)
    fun anUnknownPageSaysSoInTheMiddleOnThePageColour() {
        val states = ScreenStates(library, MainScope())
        var entry by mutableStateOf(StackEntry(0, Route.Place("none")))
        compose.setContent {
            Box(Modifier.fillMaxSize().background(Color.Red).testTag("glass")) {
                CompositionLocalProvider(LocalHoldsMotion provides true) {
                    key(entry.key) { RouteScreen(states.of(entry), StationActions.none) }
                }
            }
        }
        for ((index, route) in listOf(entry.route, Route.Station("none"), Route.Line("none")).withIndex()) {
            entry = StackEntry(index, route)
            compose.waitForIdle()
            waitFor("status.message")
            val glass = compose.onNodeWithTag("glass")
            val height = glass.getUnclippedBoundsInRoot().height.value
            val message = compose.onNodeWithTag("status.message").getUnclippedBoundsInRoot()
            assertEquals("$route", height / 2, (message.top + message.bottom).value / 2, 1f)
            val pixels = glass.captureToImage().toPixelMap()
            assertEquals("$route", JRColor.BgPage.argb(isDark = false), pixels[4, pixels.height - 4].toArgb())
        }
    }

    @Test
    fun theBackButtonIsReadBeforeThePage() {
        val service = AccessibilityServiceInfo().apply { feedbackType = AccessibilityServiceInfo.FEEDBACK_SPOKEN }
        val manager = compose.activity.getSystemService(AccessibilityManager::class.java)
        shadowOf(manager).setEnabledAccessibilityServiceList(listOf(service))
        shadowOf(manager).setEnabled(true)
        val states = ScreenStates(library, MainScope())
        compose.setContent {
            CompositionLocalProvider(LocalHoldsMotion provides true) {
                RouteScreen(states.of(StackEntry(0, Route.Station("Q801046"))), StationActions.none)
            }
        }
        waitFor("station.openMap")
        val back = compose.onNodeWithTag("screen.back").fetchSemanticsNode()
        val title = compose.onAllNodesWithText("Kyōto Station").onFirst().fetchSemanticsNode()
        val reader = checkNotNull((back.root as ViewRootForTest).view.accessibilityNodeProvider)
        val read = generateSequence(back.id) { next(reader, it) }.take(LONGEST_PAGE).toList()
        assertTrue("${title.id} is not read after the back button, only $read", title.id in read)
    }

    private fun next(reader: AccessibilityNodeProvider, id: Int): Int? {
        val node = reader.createAccessibilityNodeInfo(id) ?: return null
        reader.addExtraDataToAccessibilityNodeInfo(id, node, READ_NEXT, null)
        return node.extras.getInt(READ_NEXT, -1).takeIf { it != -1 }
    }

    private companion object {
        const val LONGEST_PAGE = 200
        const val READ_NEXT = "android.view.accessibility.extra.EXTRA_DATA_TEST_TRAVERSALBEFORE_VAL"

        const val WAIT = 20_000L
        val pages = listOf(
            Route.Station("Q801046") to "station.openMap",
            Route.Nearby("Q801046") to "explore.header",
            Route.Place("Q1046403") to "place.maps",
            Route.Line("Q1157044-jr-west") to "line.trace"
        )
    }
}

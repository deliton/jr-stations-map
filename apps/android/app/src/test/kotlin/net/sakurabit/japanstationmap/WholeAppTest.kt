package net.sakurabit.japanstationmap

import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager.FEATURE_VULKAN_HARDWARE_VERSION
import androidx.compose.ui.test.SemanticsMatcher
import androidx.compose.ui.test.SemanticsNodeInteraction
import androidx.compose.ui.test.hasClickAction
import androidx.compose.ui.test.hasTestTag
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.v2.createEmptyComposeRule
import androidx.compose.ui.test.onFirst
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performTextInput
import androidx.test.core.app.ActivityScenario
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import org.junit.After
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.maplibre.android.camera.CameraPosition
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import org.robolectric.annotation.Implementation
import org.robolectric.annotation.Implements

@Implements(className = "org.maplibre.android.maps.NativeMapView", isInAndroidSdk = false)
class BlankMap {
    @Implementation
    fun nativeGetCameraPosition(): CameraPosition = CameraPosition.DEFAULT
}

@RunWith(AndroidJUnit4::class)
@Config(
    sdk = [36],
    qualifiers = "en-rUS-w375dp-h812dp-xxhdpi",
    shadows = [BlankMap::class],
    instrumentedPackages = ["org.maplibre.android"]
)
class WholeAppTest {
    @get:Rule
    val compose = createEmptyComposeRule()
    private val app = ApplicationProvider.getApplicationContext<Context>()
    private var screen: ActivityScenario<MainActivity>? = null

    @Before
    fun answered() {
        shadowOf(app.packageManager).setSystemFeature(FEATURE_VULKAN_HARDWARE_VERSION, true)
        app.applicationInfo.flags = app.applicationInfo.flags or ApplicationInfo.FLAG_DEBUGGABLE
        app.getSharedPreferences(AppViewModel.SETTINGS, Context.MODE_PRIVATE)
            .edit().putBoolean("onboarding.locationChosen", true).commit()
    }

    @After
    fun close() {
        screen?.close()
    }

    private fun start(extras: Intent.() -> Unit) {
        val launch = Intent(app, MainActivity::class.java)
            .putExtra(LaunchOptions.SKIP_SPLASH, true)
            .putExtra(LaunchOptions.DRAWN_PHOTOS, true)
            .apply(extras)
        screen = ActivityScenario.launch(launch)
    }

    private fun see(matcher: SemanticsMatcher): SemanticsNodeInteraction {
        compose.waitUntil("nothing with ${matcher.description}", WAIT) {
            compose.onAllNodes(matcher).fetchSemanticsNodes().isNotEmpty()
        }
        return compose.onAllNodes(matcher).onFirst()
    }

    private fun back() = screen?.onActivity { it.onBackPressedDispatcher.onBackPressed() }

    @Test
    fun aRouteOpensOverTheMapAndSearchLeadsToAStation() {
        start { putExtra(LaunchOptions.ROUTE, "credits") }
        see(hasTestTag("credits"))
        back()
        compose.waitUntil(WAIT) { compose.onAllNodes(hasTestTag("credits")).fetchSemanticsNodes().isEmpty() }
        see(hasTestTag("home.search")).performClick()
        see(hasTestTag("search.field")).performTextInput("Kyoto")
        see(hasTestTag("search.results"))
        see(hasText("JR Kyoto Line ·", substring = true).and(hasClickAction())).performClick()
        see(hasTestTag("station.openMap"))
        back()
        see(hasTestTag("home.search"))
    }

    @Test
    fun theFlagOpensTheCatalogInsteadOfTheApp() {
        start { putExtra(LaunchOptions.PLAYBOOK, true) }
        see(hasTestTag("playbook.list"))
    }

    private companion object {
        const val WAIT = 30_000L
    }
}

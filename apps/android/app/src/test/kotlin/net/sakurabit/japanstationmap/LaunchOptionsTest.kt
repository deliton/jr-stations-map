package net.sakurabit.japanstationmap

import android.app.Application
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.os.Bundle
import androidx.test.core.app.ApplicationProvider
import kotlin.time.Duration
import kotlin.time.Duration.Companion.milliseconds
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [36])
class LaunchOptionsTest {
    private fun extras(fill: Bundle.() -> Unit) = Bundle().apply(fill)

    @Test
    fun extrasPickTheScreenAndOptions() {
        val options = LaunchOptions.of(
            extras {
                putBoolean("skipSplash", true)
                putString("route", "station/Q801046")
            }
        )
        assertEquals(Route.Station("Q801046"), options.route)
        assertEquals(Duration.ZERO, options.splashHold)
        assertFalse(options.showsPlaybook || options.drawsPhotos)
        assertEquals(2500.milliseconds, LaunchOptions.of(extras { putFloat("splashSeconds", 2.5f) }).splashHold)
        assertTrue(LaunchOptions.of(extras { putBoolean("playbook", true) }).showsPlaybook)
        assertTrue(LaunchOptions.of(extras { putBoolean("drawnPhotos", true) }).drawsPhotos)
        assertNull(LaunchOptions.of(extras { putString("route", "town/Q1") }).route)
    }

    @Test
    fun withoutExtrasTheSplashHoldsAsLongAsOnTheIphone() {
        assertEquals(1400.milliseconds, LaunchOptions.of(null).splashHold)
        assertEquals(LaunchOptions(), LaunchOptions.of(extras { putBoolean("other", true) }))
    }

    @Test
    fun aReleaseBuildIgnoresTheExtras() {
        val app = ApplicationProvider.getApplicationContext<Application>()
        val intent = Intent().putExtra("route", "credits")
        app.applicationInfo.flags = app.applicationInfo.flags or ApplicationInfo.FLAG_DEBUGGABLE
        assertEquals(Route.Credits, LaunchOptions.of(app, intent).route)
        app.applicationInfo.flags = app.applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE.inv()
        assertEquals(LaunchOptions(), LaunchOptions.of(app, intent))
    }
}

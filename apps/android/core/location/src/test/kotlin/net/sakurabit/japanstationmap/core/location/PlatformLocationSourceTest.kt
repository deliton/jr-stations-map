package net.sakurabit.japanstationmap.core.location

import android.Manifest
import android.app.Application
import android.location.Location
import android.location.LocationManager
import android.os.Looper
import android.os.SystemClock
import androidx.activity.ComponentActivity
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.test.junit4.v2.createAndroidComposeRule
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import net.sakurabit.japanstationmap.core.data.Coordinate
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config

@RunWith(AndroidJUnit4::class)
@Config(sdk = [36])
class PlatformLocationSourceTest {
    @get:Rule
    val rule = createAndroidComposeRule<ComponentActivity>()
    private val app = ApplicationProvider.getApplicationContext<Application>()
    private val manager = app.getSystemService(LocationManager::class.java)
    private val events = mutableListOf<LocationEvent>()
    private val source = PlatformLocationSource(app).also { it.onEvent = events::add }

    private fun allow() = shadowOf(app).grantPermissions(Manifest.permission.ACCESS_FINE_LOCATION)

    private fun turnOn(provider: String = LocationManager.GPS_PROVIDER) = shadowOf(manager).apply {
        setLocationEnabled(true)
        setProviderEnabled(provider, true)
    }

    private fun location(latitude: Double, secondsAgo: Long = 0) = Location(LocationManager.GPS_PROVIDER).apply {
        this.latitude = latitude
        longitude = 135.7588
        accuracy = 12f
        time = System.currentTimeMillis()
        elapsedRealtimeNanos = SystemClock.elapsedRealtimeNanos() - secondsAgo * 1_000_000_000
    }

    @Test
    fun aRefusalIsRememberedAndAYesForgetsIt() {
        turnOn()
        assertEquals(LocationAccess.Undecided, source.access)
        source.answer(emptyMap())
        assertEquals(emptyList<LocationEvent>(), events)
        source.answer(mapOf(Manifest.permission.ACCESS_FINE_LOCATION to false))
        assertEquals(listOf<LocationEvent>(LocationEvent.Access(LocationAccess.Denied)), events)
        assertTrue(StoredPermissionMemory(app).isRefused)
        allow()
        source.answer(mapOf(Manifest.permission.ACCESS_FINE_LOCATION to true))
        assertEquals(LocationEvent.Access(LocationAccess.Allowed), events.last())
        assertFalse(StoredPermissionMemory(app).isRefused)
    }

    @Test
    fun withoutPermissionNothingStarts() {
        turnOn()
        source.start()
        assertTrue(shadowOf(manager).getLocationUpdateListeners().isEmpty())
    }

    @Test
    fun aNewPositionArrivesUntilTheMapStopsAsking() {
        allow()
        turnOn()
        source.start()
        source.start()
        assertEquals(1, shadowOf(manager).getLocationUpdateListeners().size)
        shadowOf(manager).simulateLocation(location(34.9858))
        shadowOf(Looper.getMainLooper()).idle()
        assertEquals(LocationEvent.Fix(UserFix(Coordinate(34.9858, 135.7588), 12.0)), events.last())
        source.stop()
        assertTrue(shadowOf(manager).getLocationUpdateListeners().isEmpty())
    }

    @Test
    fun theLastKnownPositionComesFirstUnlessItIsOld() {
        allow()
        turnOn()
        shadowOf(manager).setLastKnownLocation(LocationManager.GPS_PROVIDER, location(34.9858, secondsAgo = 3600))
        source.start()
        assertEquals(emptyList<LocationEvent>(), events)
        source.stop()
        shadowOf(manager).setLastKnownLocation(LocationManager.GPS_PROVIDER, location(34.9858))
        source.start()
        assertEquals(1, events.size)
    }

    @Test
    fun theScreenAsksForBothPermissionsAndLooksAgainWhenItComesBack() {
        var isShown by mutableStateOf(true)
        rule.setContent { if (isShown) LocationPermission(source) }
        rule.waitForIdle()
        assertEquals(1, events.size)
        rule.runOnUiThread { source.ask() }
        val asked = shadowOf(rule.activity).lastRequestedPermission.requestedPermissions.toList()
        val both = listOf(Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION)
        assertEquals(both, asked)
        isShown = false
        rule.waitForIdle()
        assertNull(source.asker)
    }
}

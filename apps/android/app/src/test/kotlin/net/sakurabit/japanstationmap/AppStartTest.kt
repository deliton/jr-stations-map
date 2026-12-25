package net.sakurabit.japanstationmap

import android.content.Context
import android.content.Intent
import android.content.pm.ActivityInfo
import android.content.pm.PackageManager
import androidx.test.core.app.ApplicationProvider
import java.io.File
import java.io.OutputStream
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [36])
class AppStartTest {
    private val app = ApplicationProvider.getApplicationContext<Context>()

    private fun name() = app.applicationInfo.loadLabel(app.packageManager).toString()

    @Test
    fun theIconSaysStationMap() {
        assertEquals("Station Map", name())
    }

    @Test
    @Config(qualifiers = "ja")
    fun theIconSpeaksJapanese() {
        assertEquals("日本駅マップ", name())
    }

    @Test
    fun theAppStandsUprightAndKeepsItsScreensWhenThePhoneChanges() {
        val launch = Intent(app, MainActivity::class.java)
        val activity = launch.resolveActivityInfo(app.packageManager, PackageManager.GET_META_DATA)
        assertEquals(ActivityInfo.SCREEN_ORIENTATION_PORTRAIT, activity.screenOrientation)
        val kept = ActivityInfo.CONFIG_LOCALE or ActivityInfo.CONFIG_UI_MODE or ActivityInfo.CONFIG_FONT_SCALE
        assertEquals(kept, activity.configChanges and kept)
    }

    @Test
    fun theAppAsksOnlyForTheNetworkAndTheLocation() {
        val info = app.packageManager.getPackageInfo(app.packageName, PackageManager.GET_PERMISSIONS)
        val asked = info.requestedPermissions.orEmpty().filter { it.startsWith("android.permission.") }
        val allowed = listOf("INTERNET", "ACCESS_NETWORK_STATE", "ACCESS_COARSE_LOCATION", "ACCESS_FINE_LOCATION")
        assertEquals(allowed.map { "android.permission.$it" }.toSet(), asked.toSet())
    }

    @Test
    fun shipsTheSharedDatabaseWhole() {
        val source = File(checkNotNull(System.getProperty("jr.database")))
        val shipped = app.assets.open(source.name).use { it.copyTo(OutputStream.nullOutputStream()) }
        assertEquals(source.length(), shipped)
    }
}

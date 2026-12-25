package net.sakurabit.japanstationmap.core.data

import android.content.Context
import android.content.res.Configuration
import android.net.ConnectivityManager
import android.os.LocaleList
import androidx.test.core.app.ApplicationProvider
import java.util.Locale
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [36])
class PhoneTest {
    private val context = ApplicationProvider.getApplicationContext<Context>()

    @Test
    fun theAppCarriesTheDatabaseOfTheRepository() = runBlocking {
        val stations = BundledStations(context)
        val file = stations.file()
        assertEquals(Bundled.file.length(), file.length())
        assertEquals(file, stations.file())
        assertTrue(file.path.startsWith(context.noBackupFilesDir.path))
        stations.library().use { assertEquals(Bundled.library.dataset(), it.dataset()) }
        stations.map().use { map -> assertEquals(Bundled.ranked.size, map.stations(StationLanguage.English).size) }
    }

    @Test
    fun settingsSurviveARestart() {
        RecentSearchStore(PreferencesStorage(context)).add("京都")
        AppSettings(PreferencesStorage(context)).hasChosenLocation = true
        assertEquals(listOf("京都"), RecentSearchStore(PreferencesStorage(context)).items.value)
        assertTrue(AppSettings(PreferencesStorage(context)).hasChosenLocation)
    }

    @Test
    fun theLanguageFollowsTheListOfThePhone() {
        val phone = Configuration().apply { setLocales(LocaleList.forLanguageTags("pt-BR,ja-JP,en-US")) }
        assertEquals(StationLanguage.Japanese, phone.stationLanguage)
        assertEquals(Locale.forLanguageTag("ja-BR"), phone.appLocale)
        assertEquals(3, phone.phoneLanguages.size)
    }

    @Test
    fun theConnectionComingBackTriesThePhotosAgain() {
        val connections = context.getSystemService(ConnectivityManager::class.java)
        val retry = PhotoRetry()
        val watch = ConnectionWatch(retry)
        watch.start(context)
        watch.start(context)
        val callback = shadowOf(connections).networkCallbacks.single()
        assertEquals(0, retry.round.value)
        val network = checkNotNull(connections.activeNetwork)
        callback.onLost(network)
        callback.onAvailable(network)
        assertEquals(1, retry.round.value)
    }
}

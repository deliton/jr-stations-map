package net.sakurabit.japanstationmap

import java.io.File
import kotlin.time.Duration
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.launch
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.advanceTimeBy
import kotlinx.coroutines.test.currentTime
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest
import net.sakurabit.japanstationmap.core.data.FailingStore
import net.sakurabit.japanstationmap.core.data.MemoryStorage
import net.sakurabit.japanstationmap.core.data.PhotoStore
import net.sakurabit.japanstationmap.core.data.SettingsStorage
import net.sakurabit.japanstationmap.core.data.StationDatabaseException
import net.sakurabit.japanstationmap.core.data.StationSample
import net.sakurabit.japanstationmap.core.data.StationStore
import net.sakurabit.japanstationmap.core.location.LocationAccess
import net.sakurabit.japanstationmap.core.location.LocationEvent
import net.sakurabit.japanstationmap.core.location.LocationModel
import net.sakurabit.japanstationmap.core.location.LocationSource
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@OptIn(ExperimentalCoroutinesApi::class)
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [36])
class AppModelTest {
    @get:Rule
    val folder = TemporaryFolder()

    private val quick = LaunchOptions(splashHold = Duration.ZERO)

    private fun TestScope.model(
        store: StationStore?,
        storage: SettingsStorage = MemoryStorage(),
        options: LaunchOptions = quick
    ): AppModel {
        val services = AppServices(
            storage = storage,
            photos = PhotoStore(File(folder.root, "photos"), fetch = { ByteArray(0) }),
            location = LocationModel(QuietSource, backgroundScope),
            open = { AppStores(store ?: throw StationDatabaseException.Open("missing"), map = null) }
        )
        return AppModel(services, options, StationSample.kyotoSummary.coordinate)
    }

    @Test
    fun aFirstLaunchAsksAboutLocation() = runTest {
        val model = model(OneStation())
        assertEquals(AppPhase.Splash, model.phase)
        model.start()
        assertEquals(AppPhase.Onboarding, model.phase)
        assertNotNull(model.stores)
        model.finishOnboarding()
        assertEquals(AppPhase.Ready, model.phase)
        assertTrue(model.services.settings.hasChosenLocation)
    }

    @Test
    fun aLaterLaunchGoesStraightToTheMap() = runTest {
        val storage = MemoryStorage()
        model(OneStation(), storage).finishOnboarding()
        val model = model(OneStation(), storage)
        model.start()
        assertEquals(AppPhase.Ready, model.phase)
    }

    @Test
    fun unreadableDataFailsTheLaunchAndRetryGoesBackThroughTheSplash() = runTest {
        for (store in listOf(null, FailingStore())) {
            val model = model(store)
            model.start()
            assertEquals(AppPhase.Failed, model.phase)
            assertNull(model.stores)
            val before = model.attempt
            model.retry()
            assertEquals(AppPhase.Splash, model.phase)
            assertEquals(before + 1, model.attempt)
        }
    }

    @Test
    fun theSplashHoldsAndTheHeavyWorkWaitsForItsDrawing() = runTest {
        val model = model(OneStation(), options = LaunchOptions())
        val start = launch { model.start() }
        advanceTimeBy(1_090)
        assertNull("the station page is laid out while the mark is drawn", model.warmUp)
        advanceTimeBy(20)
        assertNotNull(model.warmUp)
        advanceTimeBy(280)
        assertEquals(AppPhase.Splash, model.phase)
        start.join()
        assertEquals(1_400, currentTime)
        assertEquals(AppPhase.Onboarding, model.phase)
        assertNull(model.warmUp)
    }

    @Test
    fun startingAgainAfterTheScreenComesBackDoesNothing() = runTest {
        val model = model(OneStation())
        model.start()
        val stores = model.stores
        model.start()
        runCurrent()
        assertTrue(stores === model.stores)
    }

    @Test
    fun aLaunchRouteOpensThatScreen() = runTest {
        val model = model(OneStation(), options = quick.copy(route = Route.Line("x")))
        assertEquals(listOf(Route.Line("x")), model.router.path)
    }

    private object QuietSource : LocationSource {
        override val access = LocationAccess.Undecided
        override var onEvent: ((LocationEvent) -> Unit)? = null

        override fun ask() = Unit

        override fun start() = Unit

        override fun stop() = Unit
    }
}

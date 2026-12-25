package net.sakurabit.japanstationmap

import androidx.compose.runtime.Stable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import kotlin.time.Duration
import kotlin.time.Duration.Companion.seconds
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.async
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.delay
import net.sakurabit.japanstationmap.core.data.AppSettings
import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.PhotoRetry
import net.sakurabit.japanstationmap.core.data.PhotoStore
import net.sakurabit.japanstationmap.core.data.RecentSearchStore
import net.sakurabit.japanstationmap.core.data.SettingsStorage
import net.sakurabit.japanstationmap.core.data.StationMapStore
import net.sakurabit.japanstationmap.core.data.StationStore
import net.sakurabit.japanstationmap.core.design.Motion
import net.sakurabit.japanstationmap.core.location.LocationModel
import net.sakurabit.japanstationmap.feature.station.StationContent
import net.sakurabit.japanstationmap.feature.station.StationWarmUp

enum class AppPhase { Splash, Onboarding, Ready, Failed }

class AppStores(val stations: StationStore, val map: StationMapStore?)

class AppServices(
    storage: SettingsStorage,
    val photos: PhotoStore,
    val location: LocationModel,
    val open: suspend () -> AppStores
) {
    val settings = AppSettings(storage)
    val recents = RecentSearchStore(storage)
    val photoRetry = PhotoRetry()
}

@Stable
class AppModel(val services: AppServices, options: LaunchOptions, private val warmUpNear: Coordinate) {
    val router = Router(options.route)
    private val splashHold = options.splashHold
    var phase by mutableStateOf(AppPhase.Splash)
        private set
    var stores: AppStores? by mutableStateOf(null)
        private set
    var warmUp: StationContent? by mutableStateOf(null)
        private set
    var attempt by mutableIntStateOf(0)
        private set
    private var started = -1

    private class Opened(val stores: AppStores, val sample: StationContent?)

    suspend fun start() {
        if (started == attempt) return
        services.location.start()
        val opened = held { read() }
        started = attempt
        stores = opened?.stores
        warmUp = null
        phase = phase(stores)
        services.photos.purge()
    }

    fun retry() {
        phase = AppPhase.Splash
        attempt += 1
    }

    fun finishOnboarding() {
        services.settings.hasChosenLocation = true
        phase = AppPhase.Ready
    }

    private fun phase(stores: AppStores?): AppPhase = when {
        stores == null -> AppPhase.Failed
        services.settings.hasChosenLocation -> AppPhase.Ready
        else -> AppPhase.Onboarding
    }

    private suspend fun held(read: suspend () -> Opened?): Opened? = coroutineScope {
        val drawing = minOf(splashHold, Motion.DRAW_SECONDS.seconds)
        val rest = async { delay(splashHold) }
        val opened = async { read() }
        delay(drawing)
        opened.await().also {
            if (splashHold > Duration.ZERO) warmUp = it?.sample
            rest.await()
        }
    }

    private suspend fun read(): Opened? = try {
        val stores = services.open()
        stores.stations.dataset()
        Opened(stores, StationWarmUp.sample(stores.stations, warmUpNear))
    } catch (cancelled: CancellationException) {
        throw cancelled
    } catch (_: Exception) {
        null
    }
}

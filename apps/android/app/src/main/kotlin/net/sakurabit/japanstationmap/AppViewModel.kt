package net.sakurabit.japanstationmap

import android.app.Application
import android.content.Context
import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import java.io.File
import net.sakurabit.japanstationmap.core.data.BundledStations
import net.sakurabit.japanstationmap.core.data.ConnectionWatch
import net.sakurabit.japanstationmap.core.data.PhotoDownload
import net.sakurabit.japanstationmap.core.data.PhotoStore
import net.sakurabit.japanstationmap.core.data.PreferencesStorage
import net.sakurabit.japanstationmap.core.location.LocationModel
import net.sakurabit.japanstationmap.core.location.PlatformLocationSource
import net.sakurabit.japanstationmap.feature.map.StationMapDefaults
import net.sakurabit.japanstationmap.feature.places.DrawnPhoto

class AppViewModel(app: Application, options: LaunchOptions) : ViewModel() {
    val locationSource = PlatformLocationSource(app)
    private val stations = BundledStations(app)
    val model = AppModel(
        services = AppServices(
            storage = PreferencesStorage(app.getSharedPreferences(SETTINGS, Context.MODE_PRIVATE)),
            photos = photos(app, options),
            location = LocationModel(locationSource, viewModelScope),
            open = { AppStores(stations.library(), stations.map()) }
        ),
        options = options,
        warmUpNear = StationMapDefaults.start.center
    )

    init {
        ConnectionWatch(model.services.photoRetry).start(app)
    }

    private fun photos(app: Application, options: LaunchOptions): PhotoStore = if (options.drawsPhotos) {
        PhotoStore(File(app.cacheDir, "DrawnPhotos"), fetch = DrawnPhoto::fetch)
    } else {
        PhotoDownload.liveStore(app.cacheDir)
    }

    companion object {
        const val SETTINGS = "settings"
    }
}

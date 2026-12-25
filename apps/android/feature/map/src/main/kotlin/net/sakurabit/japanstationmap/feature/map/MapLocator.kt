package net.sakurabit.japanstationmap.feature.map

import net.sakurabit.japanstationmap.core.data.MapRegion
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import net.sakurabit.japanstationmap.core.data.NearbyStation
import net.sakurabit.japanstationmap.core.data.StationStore
import net.sakurabit.japanstationmap.core.location.LocationAccess
import net.sakurabit.japanstationmap.core.location.LocationModel
import net.sakurabit.japanstationmap.core.location.UserFix

enum class LocationNotice {
    Off,
    Far,
    Unknown,
}

data class MapMove(
    val region: MapRegion,
    val glides: Boolean = false,
    val number: Int = 0,
)

class MapLocator {
    var move by mutableStateOf(MapMove(StationMapDefaults.start))
        private set
    var notice by mutableStateOf<LocationNotice?>(null)
    var nearestId by mutableStateOf<String?>(null)
        private set
    var isMovedByHand = false
    private var openedId: String? = null
    private var isOpening = true
    private var isWaiting = false

    suspend fun update(
        fix: UserFix?,
        store: StationStore?,
        picker: MapSelectionModel,
    ) {
        if (fix == null || store == null) {
            nearestId = null
            return
        }
        val found = reading { store.nearestStations(fix.coordinate, 1) } ?: return
        val station = found.firstOrNull { it.meters <= REACH_METERS }
        nearestId = station?.id
        if (isWaiting) {
            recenter(fix, station, picker)
        } else if (isOpening) {
            open(fix, station, picker)
        }
    }

    suspend fun locate(
        location: LocationModel,
        store: StationStore?,
        picker: MapSelectionModel,
    ) {
        if (location.access == LocationAccess.Denied) {
            notice = LocationNotice.Off
            return
        }
        isWaiting = true
        location.request()
        location.fix?.let { update(it, store, picker) }
    }

    fun fail() {
        if (!isWaiting) return
        isWaiting = false
        notice = LocationNotice.Unknown
    }

    private suspend fun recenter(
        fix: UserFix,
        station: NearbyStation?,
        picker: MapSelectionModel,
    ) {
        isWaiting = false
        isOpening = false
        if (station == null) {
            notice = LocationNotice.Far
            return
        }
        go(MapFraming.region(fix.coordinate, station.station.coordinate, fix.accuracyMeters), glides = true)
        picker.arrive(station.id)
    }

    private suspend fun open(
        fix: UserFix,
        station: NearbyStation?,
        picker: MapSelectionModel,
    ) {
        if (isMovedByHand || picker.isTapped) {
            isOpening = false
            return
        }
        isOpening = !fix.isExact
        if (station == null || station.id == openedId) return
        if (openedId != null && !fix.isExact) return
        openedId = station.id
        go(MapFraming.region(station.station.coordinate, fix.coordinate, fix.accuracyMeters), glides = false)
        picker.arrive(station.id)
    }

    private fun go(
        region: MapRegion,
        glides: Boolean,
    ) {
        move = MapMove(region, glides, move.number + 1)
    }

    companion object {
        const val REACH_METERS = 150_000.0
    }
}

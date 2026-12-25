package net.sakurabit.japanstationmap.feature.places

import net.sakurabit.japanstationmap.core.data.LineSummary
import net.sakurabit.japanstationmap.core.data.PlaceDetail
import net.sakurabit.japanstationmap.core.data.PlaceStation
import net.sakurabit.japanstationmap.core.data.StationStore
import net.sakurabit.japanstationmap.core.design.ScreenCredits

data class PlaceStationItem(val link: PlaceStation, val lines: List<LineSummary>) {
    val id: String get() = link.id
}

data class PlaceContent(val place: PlaceDetail, val stations: List<PlaceStationItem>) {
    companion object {
        suspend fun load(id: String, store: StationStore?): PlaceContent? {
            val place = store?.place(id) ?: return null
            val stations = place.stations.map { link ->
                PlaceStationItem(link, store.station(link.id)?.lines.orEmpty().map { it.line })
            }
            return PlaceContent(place, stations)
        }
    }
}

const val OPEN_STREET_MAP_SOURCE = "openstreetmap"

val PlaceDetail.credits: ScreenCredits
    get() = ScreenCredits.of(photos = photos, sources = sources, openStreetMap = dataSource == OPEN_STREET_MAP_SOURCE)

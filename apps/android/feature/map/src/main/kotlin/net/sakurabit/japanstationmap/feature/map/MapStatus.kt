package net.sakurabit.japanstationmap.feature.map

import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.MapRegion
import net.sakurabit.japanstationmap.core.data.PlaneSize

object StationMapDefaults {
    const val LIMIT_FOR_PLACES = 300
    const val MARGIN = 0.2
    val size = PlaneSize(393.0, 759.0)
    val start = MapRegion(Coordinate(34.9858, 135.7588), 0.14, 0.14)
}

sealed interface MapStatus {
    data object Missing : MapStatus

    data object Loading : MapStatus

    data object Unreadable : MapStatus

    data object Empty : MapStatus

    data class Stations(
        val total: Int,
    ) : MapStatus

    data class Part(
        val shown: Int,
        val total: Int,
    ) : MapStatus

    val showsPlaces: Boolean
        get() =
            when (this) {
                Empty, is Stations -> true
                is Part -> total <= StationMapDefaults.LIMIT_FOR_PLACES
                Missing, Loading, Unreadable -> false
            }

    companion object {
        fun describe(
            shown: Int,
            total: Int,
        ): MapStatus =
            when (total) {
                0 -> Empty
                shown -> Stations(total)
                else -> Part(shown, total)
            }
    }
}

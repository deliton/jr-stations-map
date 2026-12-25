package net.sakurabit.japanstationmap.feature.map

import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.PlanePoint
import net.sakurabit.japanstationmap.core.data.StationDensity

data class FlatMap(val sight: MapSight) {
    private val center = spot(sight.center)

    fun place(coordinate: Coordinate): PlanePoint =
        StationDensity.turned((spot(coordinate) - center) * sight.scale, sight.heading)

    fun coordinate(point: PlanePoint): Coordinate =
        worldPlace(center + StationDensity.turned(point, -sight.heading) / sight.scale)
}

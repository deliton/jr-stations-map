package net.sakurabit.japanstationmap.feature.map

import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.MapRegion
import net.sakurabit.japanstationmap.core.data.PlanePoint
import net.sakurabit.japanstationmap.core.data.PlaneSize
import net.sakurabit.japanstationmap.core.data.StationDensity
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.atan
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sinh

object MapFraming {
    const val CLOSEST = 0.05
    const val MARGIN = 2.6

    fun region(
        center: Coordinate,
        other: Coordinate,
        accuracy: Double,
    ): MapRegion {
        val circle = accuracy / METERS_PER_DEGREE
        val latitude = abs(center.latitude - other.latitude) + circle
        val longitude = abs(center.longitude - other.longitude) + circle
        return MapRegion(center, max(CLOSEST, latitude * MARGIN), max(CLOSEST, longitude * MARGIN))
    }
}

const val METERS_PER_DEGREE = 111_320.0

fun spot(place: Coordinate): PlanePoint = StationDensity.position(place)

fun worldPlace(spot: PlanePoint): Coordinate =
    Coordinate(
        latitude = atan(sinh((0.5 - spot.y) * 2 * PI)) * 180 / PI,
        longitude = (spot.x - 0.5) * 360,
    )

data class MapSight(
    val center: Coordinate,
    val scale: Double,
    val heading: Double = 0.0,
    val pitch: Double = 0.0,
) {
    fun region(size: PlaneSize): MapRegion {
        val (across, along) = spread(size.width, size.height, heading * PI / 180)
        val middle = spot(center)
        val half = along / scale / 2
        val north = worldPlace(PlanePoint(middle.x, middle.y - half)).latitude
        val south = worldPlace(PlanePoint(middle.x, middle.y + half)).latitude
        return MapRegion(center, north - south, across / scale * 360)
    }

    companion object {
        fun showing(
            region: MapRegion,
            size: PlaneSize,
        ): MapSight {
            val across = region.longitudeSpan / 360
            val top = spot(Coordinate(region.center.latitude + region.latitudeSpan / 2, region.center.longitude))
            val bottom = spot(Coordinate(region.center.latitude - region.latitudeSpan / 2, region.center.longitude))
            return MapSight(region.center, min(size.width / across, size.height / (bottom.y - top.y)))
        }
    }
}

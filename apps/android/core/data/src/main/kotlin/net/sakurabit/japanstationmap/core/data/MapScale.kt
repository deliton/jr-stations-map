package net.sakurabit.japanstationmap.core.data

import kotlin.math.PI
import kotlin.math.cos

data class MapScale(val origin: Coordinate, val metersPerPoint: Double) {
    private val latitudePerPoint = metersPerPoint / METERS_PER_DEGREE
    private val longitudePerPoint = latitudePerPoint / cos(origin.latitude * PI / 180)

    fun offset(of: Coordinate): PlaneSize = PlaneSize(
        width = (of.longitude - origin.longitude) / longitudePerPoint,
        height = (origin.latitude - of.latitude) / latitudePerPoint,
    )

    fun coordinate(at: PlaneSize): Coordinate = Coordinate(
        latitude = origin.latitude - at.height * latitudePerPoint,
        longitude = origin.longitude + at.width * longitudePerPoint,
    )

    companion object {
        const val METERS_PER_DEGREE = 111_320.0
    }
}

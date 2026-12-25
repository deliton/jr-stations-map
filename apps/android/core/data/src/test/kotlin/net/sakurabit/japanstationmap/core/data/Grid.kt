package net.sakurabit.japanstationmap.core.data

import kotlin.math.PI
import kotlin.math.cos

object Grid {
    private val origin = Coordinate(35.0, 135.0)
    private const val METERS_PER_DEGREE = Coordinate.EARTH_RADIUS * PI / 180

    fun at(east: Double, north: Double = 0.0): Coordinate {
        val scale = cos(origin.latitude * PI / 180) * METERS_PER_DEGREE
        return Coordinate(origin.latitude + north / METERS_PER_DEGREE, origin.longitude + east / scale)
    }

    fun close(first: Coordinate?, second: Coordinate?, within: Double = 1.0): Boolean =
        first != null && second != null && first.meters(second) <= within

    fun station(id: String, east: Double, north: Double = 0.0): StationSummary =
        StationSummary(id, LocalizedText(id, id), reading = null, coordinate = at(east, north), city = null)
}

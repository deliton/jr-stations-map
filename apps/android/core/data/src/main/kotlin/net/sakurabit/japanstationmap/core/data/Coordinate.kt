package net.sakurabit.japanstationmap.core.data

import kotlin.math.PI
import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.sin
import kotlin.math.sqrt

data class Coordinate(val latitude: Double, val longitude: Double) {
    fun reach(ofDegrees: Double): Double = meters(Coordinate(latitude, longitude + ofDegrees))

    fun meters(to: Coordinate): Double {
        val lat1 = latitude * PI / 180
        val lat2 = to.latitude * PI / 180
        val dLat = lat2 - lat1
        val dLon = (to.longitude - longitude) * PI / 180
        val haversine = sin(dLat / 2) * sin(dLat / 2) + cos(lat1) * cos(lat2) * sin(dLon / 2) * sin(dLon / 2)
        return 2 * EARTH_RADIUS * atan2(sqrt(haversine), sqrt(1 - haversine))
    }

    companion object {
        const val EARTH_RADIUS = 6_371_000.0
    }
}

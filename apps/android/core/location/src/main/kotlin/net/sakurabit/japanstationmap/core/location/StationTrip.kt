package net.sakurabit.japanstationmap.core.location

import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.TravelDistance
import kotlin.math.ceil
import kotlin.math.max

data class StationTrip(
    val distance: TravelDistance,
    val walkMinutes: Int?,
) {
    companion object {
        const val LONGEST_WALK = 60
        const val DETOUR = 1.2
        const val METERS_PER_MINUTE = 80.0

        fun between(
            fix: UserFix?,
            station: Coordinate,
        ): StationTrip? {
            if (fix == null) return null
            val distance = userDistance(fix, station) ?: return null
            val minutes = minutes(fix.coordinate.meters(station))
            return StationTrip(distance, minutes.takeIf { fix.isExact && it <= LONGEST_WALK })
        }

        fun minutes(meters: Double): Int = max(1, ceil(meters * DETOUR / METERS_PER_MINUTE).toInt())
    }
}

package net.sakurabit.japanstationmap.core.location

import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.TravelDistance
import kotlin.math.floor

const val USER_LIMIT_METERS = 3_000_000.0

fun userDistance(
    fix: UserFix?,
    target: Coordinate?,
): TravelDistance? {
    if (fix == null || target == null) return null
    val meters = fix.coordinate.meters(target)
    val isUseful = fix.isExact || meters > fix.accuracyMeters
    return if (meters <= USER_LIMIT_METERS && isUseful) distanceAway(meters) else null
}

fun distanceAway(meters: Double): TravelDistance {
    val tens = rounded(meters / 10) * 10
    if (tens < 1000) return TravelDistance.Meters(tens)
    val kilometers = meters / 1000
    return TravelDistance.RoughKilometers(
        if (kilometers < 9.95) rounded(kilometers * 10) / 10 else rounded(kilometers),
    )
}

private fun rounded(value: Double): Double = floor(value + 0.5)

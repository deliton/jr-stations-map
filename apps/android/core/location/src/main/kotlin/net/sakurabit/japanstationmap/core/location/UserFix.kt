package net.sakurabit.japanstationmap.core.location

import net.sakurabit.japanstationmap.core.data.Coordinate

data class UserFix(
    val coordinate: Coordinate,
    val accuracyMeters: Double,
) {
    val isExact: Boolean
        get() = accuracyMeters <= EXACT_METERS

    val spot: Coordinate?
        get() = coordinate.takeIf { isExact }

    fun changes(previous: UserFix?): Boolean {
        if (previous == null) return true
        return coordinate.meters(previous.coordinate) >= STEP_METERS ||
            accuracyMeters <= previous.accuracyMeters / 2 ||
            isExact != previous.isExact
    }

    companion object {
        const val EXACT_METERS = 500.0
        const val FRESH_SECONDS = 300.0
        const val STEP_METERS = 10.0

        fun from(reading: LocationReading): UserFix? {
            val accuracy = reading.accuracyMeters ?: return null
            if (accuracy < 0 || reading.ageSeconds > FRESH_SECONDS) return null
            return UserFix(reading.coordinate, accuracy)
        }
    }
}

data class LocationReading(
    val coordinate: Coordinate,
    val accuracyMeters: Double?,
    val ageSeconds: Double,
)

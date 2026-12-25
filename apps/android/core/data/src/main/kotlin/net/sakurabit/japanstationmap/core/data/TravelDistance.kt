package net.sakurabit.japanstationmap.core.data

sealed interface TravelDistance {
    data class Meters(val value: Double) : TravelDistance

    data class RoughKilometers(val value: Double) : TravelDistance

    data class Walk(val minutes: Int) : TravelDistance

    data object InStation : TravelDistance

    data class Stops(val count: Int) : TravelDistance

    data class Ferry(val minutes: Int) : TravelDistance

    val isRide: Boolean get() = this is Stops

    val isFerry: Boolean get() = this is Ferry
}

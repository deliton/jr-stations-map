package net.sakurabit.japanstationmap.core.location

import net.sakurabit.japanstationmap.core.data.Coordinate

object LocationFixtures {
    val yurakucho = UserFix(Coordinate(35.6745, 139.7628), 10.0)
    val nara = UserFix(Coordinate(34.6803, 135.8190), 10.0)
    val approximate = UserFix(Coordinate(34.6803, 135.8190), 3000.0)
    val saoPaulo = UserFix(Coordinate(-23.55, -46.63), 10.0)
}

class FakeLocationSource(
    override var access: LocationAccess = LocationAccess.Undecided,
) : LocationSource {
    override var onEvent: ((LocationEvent) -> Unit)? = null
    var asks = 0
        private set
    var starts = 0
        private set
    var stops = 0
        private set

    override fun ask() {
        asks += 1
    }

    override fun start() {
        starts += 1
    }

    override fun stop() {
        stops += 1
    }
}

package net.sakurabit.japanstationmap.feature.map

import kotlinx.coroutines.delay
import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.MapPlaceRecord
import net.sakurabit.japanstationmap.core.data.NearbyStation
import net.sakurabit.japanstationmap.core.data.PinLayer
import net.sakurabit.japanstationmap.core.data.StationArea
import net.sakurabit.japanstationmap.core.data.StationDatabaseException
import net.sakurabit.japanstationmap.core.data.StationDetail
import net.sakurabit.japanstationmap.core.data.StationHistory
import net.sakurabit.japanstationmap.core.data.StationStore
import kotlin.time.Duration
import kotlin.time.Duration.Companion.milliseconds

class SlowStationStore(
    private val slowId: String = "",
    private val placesDelay: Duration = Duration.ZERO,
    private val base: StationStore = MapFixtures.library,
) : StationStore by base {
    override suspend fun station(id: String): StationDetail? {
        if (id == slowId) delay(600.milliseconds)
        return base.station(id)
    }

    override suspend fun mapPlaces(
        layer: PinLayer,
        area: StationArea,
        limit: Int,
    ): List<MapPlaceRecord> {
        delay(placesDelay)
        return base.mapPlaces(layer, area, limit)
    }
}

class TownlessStore(
    private val base: StationStore = MapFixtures.library,
) : StationStore by base {
    override suspend fun history(stationId: String): StationHistory = base.history(stationId).copy(town = null)
}

class FailingStore(
    private val base: StationStore = MapFixtures.library,
) : StationStore by base {
    override suspend fun station(id: String): StationDetail? = throw StationDatabaseException.Query("broken")

    override suspend fun mapPlaces(
        layer: PinLayer,
        area: StationArea,
        limit: Int,
    ): List<MapPlaceRecord> = throw StationDatabaseException.Query("broken")

    override suspend fun nearestStations(
        to: Coordinate,
        limit: Int,
    ): List<NearbyStation> = throw StationDatabaseException.Query("broken")
}

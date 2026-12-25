package net.sakurabit.japanstationmap

import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.DatasetInfo
import net.sakurabit.japanstationmap.core.data.FailingStore
import net.sakurabit.japanstationmap.core.data.LineProfile
import net.sakurabit.japanstationmap.core.data.MapPlaceRecord
import net.sakurabit.japanstationmap.core.data.NearbyStation
import net.sakurabit.japanstationmap.core.data.PinLayer
import net.sakurabit.japanstationmap.core.data.PlaceDetail
import net.sakurabit.japanstationmap.core.data.PlaceSummary
import net.sakurabit.japanstationmap.core.data.StationArea
import net.sakurabit.japanstationmap.core.data.StationDetail
import net.sakurabit.japanstationmap.core.data.StationHistory
import net.sakurabit.japanstationmap.core.data.StationSample
import net.sakurabit.japanstationmap.core.data.StationStore

class OneStation(private val rest: StationStore = FailingStore()) : StationStore by rest {
    override suspend fun dataset() = DatasetInfo(schemaVersion = 4, fetchedOn = null, stationCount = 1, placeCount = 0)

    override suspend fun station(id: String): StationDetail? = StationSample.kyoto.takeIf { it.summary.id == id }

    override suspend fun history(stationId: String) = StationHistory(emptyList(), emptyList(), emptyList(), town = null)

    override suspend fun places(stationId: String): List<PlaceSummary> = emptyList()

    override suspend fun place(id: String): PlaceDetail? = null

    override suspend fun mapPlaces(layer: PinLayer, area: StationArea, limit: Int): List<MapPlaceRecord> = emptyList()

    override suspend fun line(id: String): LineProfile? = null

    override suspend fun nearestStations(to: Coordinate, limit: Int) =
        listOf(NearbyStation(StationSample.kyotoSummary, meters = 0.0))
}

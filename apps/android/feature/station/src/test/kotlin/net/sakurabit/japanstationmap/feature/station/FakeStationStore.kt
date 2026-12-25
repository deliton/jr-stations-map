package net.sakurabit.japanstationmap.feature.station

import java.io.IOException
import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.DatasetInfo
import net.sakurabit.japanstationmap.core.data.LineProfile
import net.sakurabit.japanstationmap.core.data.MapPlaceRecord
import net.sakurabit.japanstationmap.core.data.NearbyStation
import net.sakurabit.japanstationmap.core.data.PinLayer
import net.sakurabit.japanstationmap.core.data.PlaceDetail
import net.sakurabit.japanstationmap.core.data.PlaceSummary
import net.sakurabit.japanstationmap.core.data.SearchResults
import net.sakurabit.japanstationmap.core.data.StationArea
import net.sakurabit.japanstationmap.core.data.StationDetail
import net.sakurabit.japanstationmap.core.data.StationHistory
import net.sakurabit.japanstationmap.core.data.StationSample
import net.sakurabit.japanstationmap.core.data.StationStore

class FakeStationStore(
    private val detail: StationDetail? = StationSample.kyoto,
    private val profiles: List<LineProfile> = StationSample.profiles.take(1),
    private val fails: Boolean = false
) : StationStore {
    val asked = mutableListOf<String>()

    override suspend fun dataset() = DatasetInfo(schemaVersion = 3, fetchedOn = null, stationCount = 1, placeCount = 0)

    override suspend fun station(id: String): StationDetail? {
        asked.add(id)
        if (fails) throw IOException("The store does not open")
        return detail
    }

    override suspend fun history(stationId: String) =
        StationHistory(emptyList(), emptyList(), emptyList(), town = StationSample.town)

    override suspend fun line(id: String): LineProfile? = profiles.firstOrNull { it.line.id == id }

    override suspend fun places(stationId: String): List<PlaceSummary> = emptyList()

    override suspend fun place(id: String): PlaceDetail? = null

    override suspend fun mapPlaces(layer: PinLayer, area: StationArea, limit: Int): List<MapPlaceRecord> = emptyList()

    override suspend fun search(query: String): SearchResults =
        SearchResults(query, emptyList(), emptyList(), emptyList())

    override suspend fun nearestStations(to: Coordinate, limit: Int): List<NearbyStation> =
        listOfNotNull(detail).map { NearbyStation(it.summary, meters = 0.0) }.take(limit)
}

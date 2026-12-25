package net.sakurabit.japanstationmap.core.data

interface StationStore {
    suspend fun dataset(): DatasetInfo

    suspend fun station(id: String): StationDetail?

    suspend fun history(stationId: String): StationHistory

    suspend fun places(stationId: String): List<PlaceSummary>

    suspend fun place(id: String): PlaceDetail?

    suspend fun mapPlaces(layer: PinLayer, area: StationArea, limit: Int): List<MapPlaceRecord>

    suspend fun line(id: String): LineProfile?

    suspend fun search(query: String): SearchResults

    suspend fun nearestStations(to: Coordinate, limit: Int): List<NearbyStation>
}

sealed class StationDatabaseException(message: String) : Exception(message) {
    class Open(message: String) : StationDatabaseException(message)

    class Query(message: String) : StationDatabaseException(message)
}

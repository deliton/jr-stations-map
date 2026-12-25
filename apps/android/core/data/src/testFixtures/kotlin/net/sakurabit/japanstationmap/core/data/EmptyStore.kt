package net.sakurabit.japanstationmap.core.data

class EmptyStore : StationStore {
    override suspend fun dataset() = DatasetInfo(schemaVersion = 4, fetchedOn = null, stationCount = 1, placeCount = 0)

    override suspend fun station(id: String): StationDetail? = null

    override suspend fun history(stationId: String) = StationHistory(emptyList(), emptyList(), emptyList(), town = null)

    override suspend fun places(stationId: String): List<PlaceSummary> = emptyList()

    override suspend fun place(id: String): PlaceDetail? = null

    override suspend fun mapPlaces(layer: PinLayer, area: StationArea, limit: Int): List<MapPlaceRecord> = emptyList()

    override suspend fun line(id: String): LineProfile? = null

    override suspend fun search(query: String) = SearchResults(query, emptyList(), emptyList(), emptyList())

    override suspend fun nearestStations(to: Coordinate, limit: Int): List<NearbyStation> = emptyList()
}

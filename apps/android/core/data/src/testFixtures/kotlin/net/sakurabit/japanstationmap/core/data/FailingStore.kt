package net.sakurabit.japanstationmap.core.data

class FailingStore : StationStore {
    private fun fail(): Nothing = throw StationDatabaseException.Query("broken")

    override suspend fun dataset(): DatasetInfo = fail()

    override suspend fun station(id: String): StationDetail? = fail()

    override suspend fun history(stationId: String): StationHistory = fail()

    override suspend fun places(stationId: String): List<PlaceSummary> = fail()

    override suspend fun place(id: String): PlaceDetail? = fail()

    override suspend fun mapPlaces(layer: PinLayer, area: StationArea, limit: Int): List<MapPlaceRecord> = fail()

    override suspend fun line(id: String): LineProfile? = fail()

    override suspend fun search(query: String): SearchResults = fail()

    override suspend fun nearestStations(to: Coordinate, limit: Int): List<NearbyStation> = fail()
}

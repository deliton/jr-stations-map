package net.sakurabit.japanstationmap.core.data

import java.io.File
import kotlinx.coroutines.CoroutineDispatcher
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext

class StationLibrary(file: File, private val dispatcher: CoroutineDispatcher = Dispatchers.IO) :
    StationStore,
    AutoCloseable {
    private val mutex = Mutex()
    private val cache = LibraryCache(CACHE_CAPACITY)
    internal val database = StationConnection(file)
    internal val lines = LineQueries(database, cache)
    private val stations = StationQueries(database)
    private val history = HistoryQueries(database)
    private val places = PlaceQueries(database, cache, stations, history)
    private val finder = SearchQueries(database, lines, places)

    internal val cachedCount: Int get() = cache.count

    override suspend fun dataset(): DatasetInfo = cached(LibraryKey.Dataset) { stations.dataset() }

    override suspend fun station(id: String): StationDetail? = cached(LibraryKey.Station(id)) { stations.station(id) }

    override suspend fun history(stationId: String): StationHistory =
        cached(LibraryKey.History(stationId)) { history.history(stationId) }

    override suspend fun places(stationId: String): List<PlaceSummary> =
        cached(LibraryKey.Places(stationId)) { places.near(stationId) }

    override suspend fun place(id: String): PlaceDetail? = cached(LibraryKey.Place(id)) { places.place(id) }

    override suspend fun mapPlaces(layer: PinLayer, area: StationArea, limit: Int): List<MapPlaceRecord> =
        reading { places.onMap(layer, area, limit) }

    override suspend fun line(id: String): LineProfile? = cached(LibraryKey.Line(id)) { lines.profile(id) }

    override suspend fun search(query: String): SearchResults {
        val trimmed = SearchQuery.trimmed(query)
        if (!SearchQuery.isSearchable(trimmed)) return SearchResults.none(trimmed)
        return cached(LibraryKey.Search(SearchQuery.key(trimmed))) { finder.search(trimmed) }
    }

    override suspend fun nearestStations(to: Coordinate, limit: Int): List<NearbyStation> =
        cached(LibraryKey.Nearest(to, limit)) { stations.nearest(to, limit) }

    override fun close() = database.close()

    private suspend fun <Value> cached(key: LibraryKey, load: () -> Value): Value =
        reading { cache.value(key, load) }

    private suspend fun <Value> reading(read: () -> Value): Value =
        mutex.withLock { withContext(dispatcher) { read() } }

    companion object {
        const val CACHE_CAPACITY = 64
    }
}

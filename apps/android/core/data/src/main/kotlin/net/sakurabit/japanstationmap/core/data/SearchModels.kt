package net.sakurabit.japanstationmap.core.data

data class SearchResults(
    val query: String,
    val stations: List<StationSummary>,
    val lines: List<LineSummary>,
    val places: List<PlaceSearchHit>,
    val stationLines: Map<String, List<LineSummary>> = emptyMap(),
) {
    val isEmpty: Boolean
        get() = stations.isEmpty() && lines.isEmpty() && places.isEmpty()

    companion object {
        fun none(query: String): SearchResults = SearchResults(query, emptyList(), emptyList(), emptyList())
    }
}

data class PlaceSearchHit(
    val id: String,
    val category: String,
    val name: LocalizedText,
    val city: LocalizedText?,
    val coordinate: Coordinate? = null,
)

data class DatasetInfo(
    val schemaVersion: Int,
    val fetchedOn: String?,
    val stationCount: Int,
    val placeCount: Int,
) {
    val hasPlaces: Boolean get() = placeCount > 0
}

package net.sakurabit.japanstationmap.core.data

data class Photo(
    val id: String,
    val caption: LocalizedText?,
    val url: String,
    val largeUrl: String?,
    val width: Int,
    val height: Int,
    val author: String,
    val license: String,
    val sourceUrl: String?,
)

data class PlaceSummary(
    val id: String,
    val category: String,
    val name: LocalizedText,
    val coordinate: Coordinate,
    val meters: Int,
    val walkMinutes: Int,
    val stops: Int?,
    val via: LocalizedText? = null,
    val ferryMinutes: Int? = null,
    val photo: Photo? = null,
)

data class PlaceStation(val station: StationSummary, val walkMinutes: Int, val ferryMinutes: Int? = null) {
    val id: String get() = station.id
}

data class PlaceDetail(
    val id: String,
    val category: String,
    val name: LocalizedText,
    val formalName: String?,
    val city: LocalizedText?,
    val coordinate: Coordinate,
    val founded: String?,
    val heightMeters: Double?,
    val heritage: String?,
    val summary: LocalizedText?,
    val history: LocalizedText?,
    val notes: LocalizedText?,
    val website: String?,
    val dataSource: String? = null,
    val photos: List<Photo> = emptyList(),
    val stations: List<PlaceStation> = emptyList(),
    val sources: List<TextSource> = emptyList(),
)

data class MapPlaceRecord(
    val id: String,
    val category: String,
    val name: LocalizedText,
    val coordinate: Coordinate,
    val isLandmark: Boolean,
    val walkMinutes: Int?,
) {
    val kind: PlaceKind get() = PlaceKind.of(category)
}

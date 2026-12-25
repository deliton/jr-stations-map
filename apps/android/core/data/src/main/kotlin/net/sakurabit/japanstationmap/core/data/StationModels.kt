package net.sakurabit.japanstationmap.core.data

data class StationSummary(
    val id: String,
    val name: LocalizedText,
    val reading: String?,
    val coordinate: Coordinate,
    val city: LocalizedText?,
)

data class StationOperator(val id: String, val name: LocalizedText)

data class OtherLine(val operatorName: LocalizedText?, val lineName: LocalizedText)

data class StationDetail(
    val summary: StationSummary,
    val prefecture: LocalizedText?,
    val opened: String?,
    val buildingYear: Int?,
    val about: LocalizedText?,
    val codes: List<String>,
    val operators: List<StationOperator>,
    val lines: List<StationLine>,
    val otherLines: List<OtherLine>,
    val photos: List<Photo>,
) {
    val id: String get() = summary.id

    val openedYear: Int? get() = opened?.take(4)?.toIntOrNull()
}

data class NearbyStation(val station: StationSummary, val meters: Double) {
    val id: String get() = station.id
}

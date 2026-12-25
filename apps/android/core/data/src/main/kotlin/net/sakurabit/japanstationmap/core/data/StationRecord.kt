package net.sakurabit.japanstationmap.core.data

data class StationRecord(
    val id: String,
    val title: String,
    val place: Coordinate,
    val lineColors: List<String> = emptyList(),
    val lineCount: Int = 0,
    val link: List<Coordinate> = emptyList(),
    val clearance: Double = Double.POSITIVE_INFINITY,
    val isShinkansenStop: Boolean = false,
    val tagClearance: Double = 0.0,
)

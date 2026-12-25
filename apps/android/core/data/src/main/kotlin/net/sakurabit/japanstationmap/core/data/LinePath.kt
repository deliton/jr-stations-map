package net.sakurabit.japanstationmap.core.data

data class LaneMark(val start: Int, val lane: Double) {
    companion object {
        fun parse(text: String?): List<LaneMark> = text.orEmpty().split(" ").mapNotNull(::mark)

        private fun mark(text: String): LaneMark? {
            val parts = text.split(":").filter { it.isNotEmpty() }
            if (parts.size != 2) return null
            val start = parts[0].toIntOrNull() ?: return null
            val lane = parts[1].toDoubleOrNull() ?: return null
            return LaneMark(start, lane)
        }
    }
}

data class LinePath(
    val id: String,
    val lineId: String,
    val colorHex: String?,
    val coordinates: List<Coordinate>,
    val lanes: List<LaneMark> = emptyList(),
    val kind: LineKind = LineKind.Conventional,
)

enum class LineDetail(val level: Int) {
    Overview(0),
    Close(10),
    Near(14),
    ;

    companion object {
        const val OVERVIEW_SPAN = 1.0
        const val NEAR_SPAN = 0.2

        fun fitting(region: MapRegion): LineDetail =
            when {
                region.latitudeSpan <= NEAR_SPAN -> Near
                region.latitudeSpan <= OVERVIEW_SPAN -> Close
                else -> Overview
            }
    }
}

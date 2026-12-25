package net.sakurabit.japanstationmap.core.data

enum class LineKind {
    Conventional,
    Shinkansen,
    ;

    companion object {
        fun of(data: String): LineKind = if (data == "shinkansen") Shinkansen else Conventional
    }
}

data class LineSummary(
    val id: String,
    val name: LocalizedText,
    val colorHex: String?,
    val kind: LineKind,
    val operatorName: LocalizedText,
    val towardStart: LocalizedText?,
    val towardEnd: LocalizedText?,
) {
    val direction: LocalizedText
        get() {
            val start = towardStart ?: return operatorName
            val end = towardEnd ?: return operatorName
            return LocalizedText("${start.japanese} → ${end.japanese}", "${start.english} → ${end.english}")
        }
}

data class StationLine(val line: LineSummary, val code: String?) {
    val id: String get() = line.id
}

data class LineStop(
    val station: StationSummary,
    val sequence: Int,
    val code: String?,
    val branch: String? = null,
    val coveredBy: String? = null,
    val junction: String? = null,
    val rejoins: String? = null,
) {
    val id: String get() = "$sequence ${station.id}"
    val leaves: String? get() = junction ?: branch
}

data class LineSection(val sequence: Int, val line: LineSummary, val start: LocalizedText, val end: LocalizedText) {
    val id: Int get() = sequence
}

data class LineProfile(
    val line: LineSummary,
    val stops: List<LineStop>,
    val symbol: String? = null,
    val isPopularName: Boolean = false,
    val sections: List<LineSection> = emptyList(),
    val covering: List<LineSummary> = emptyList(),
    val branchNames: Map<String, LocalizedText> = emptyMap(),
    val shape: List<String> = emptyList(),
    val trace: LineTrace = LineTrace(),
)

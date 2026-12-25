package net.sakurabit.japanstationmap.core.data

sealed interface LineGroupKind {
    data object Main : LineGroupKind

    data class Branch(val junction: LocalizedText?) : LineGroupKind

    data class Part(val number: Int) : LineGroupKind
}

data class LineStopGroup(val id: String, val kind: LineGroupKind, val stops: List<LineStop>)

data class CoveredStretch(val line: LineSummary, val start: StationSummary, val end: StationSummary) {
    val id: String get() = "${line.id} ${start.id}"
}

object LineLayout {
    const val MAIN_ID = "main"
    private const val PART_PREFIX = "part-"
    private const val CODE_PREFIX = "JR-"

    fun groups(profile: LineProfile): List<LineStopGroup> {
        val members = profile.stops.groupBy { it.branch ?: MAIN_ID }
        val (main, branches) = members.keys.partition { it == MAIN_ID }
        return (main + branches).map { key ->
            LineStopGroup(key, kind(key, profile.branchNames), members.getValue(key))
        }
    }

    fun kind(key: String, names: Map<String, LocalizedText>): LineGroupKind {
        if (key == MAIN_ID) return LineGroupKind.Main
        val number = if (key.startsWith(PART_PREFIX)) key.removePrefix(PART_PREFIX).toIntOrNull() else null
        return number?.let(LineGroupKind::Part) ?: LineGroupKind.Branch(names[key])
    }

    fun stretches(profile: LineProfile): List<CoveredStretch> {
        val runs = mutableListOf<MutableList<LineStop>>()
        for (stop in profile.stops) {
            if (runs.isEmpty() || runs.last().last().coveredBy != stop.coveredBy) {
                runs += mutableListOf(stop)
            } else {
                runs.last() += stop
            }
        }
        return runs.mapNotNull { stretch(it, profile) }
    }

    private fun stretch(run: List<LineStop>, profile: LineProfile): CoveredStretch? {
        val covering = run.first().coveredBy ?: return null
        val line = profile.covering.firstOrNull { it.id == covering } ?: return null
        return CoveredStretch(line, run.first().station, run.last().station)
    }

    fun number(code: String?): String? = code?.ifEmpty { null }?.removePrefix(CODE_PREFIX)

    fun stationCount(profile: LineProfile): Int = profile.stops.distinctBy { it.station.id }.size
}

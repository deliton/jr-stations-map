package net.sakurabit.japanstationmap.feature.station

import net.sakurabit.japanstationmap.core.data.LineProfile
import net.sakurabit.japanstationmap.core.data.LocalizedText

data class LineTowards(val start: LocalizedText?, val end: LocalizedText?)

data class StationLineItem(
    val id: String,
    val name: LocalizedText,
    val colorHex: String?,
    val towards: LineTowards,
    val stretch: LineStretch,
) {
    val directions: LineTowards
        get() {
            val hasOthers = stretch.stops.size > 1
            val isFirst = hasOthers && stretch.here == 0
            val isLast = hasOthers && stretch.here == stretch.stops.lastIndex
            val end = if (stretch.isOnBranch) StopName.short(stretch.stops.last().station.name) else towards.end
            return LineTowards(towards.start.takeUnless { isFirst }, end.takeUnless { isLast })
        }

    companion object {
        fun of(profile: LineProfile, stationId: String): StationLineItem? {
            val line = profile.line
            val isLoop = line.towardStart == null && line.towardEnd == null
            val stretch = LineStretch.of(profile.stops, stationId, isLoop) ?: return null
            return StationLineItem(
                id = line.id,
                name = line.name,
                colorHex = line.colorHex,
                towards = LineTowards(line.towardStart, line.towardEnd),
                stretch = stretch,
            )
        }
    }
}

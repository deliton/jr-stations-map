package net.sakurabit.japanstationmap.feature.map

import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.LineKind
import net.sakurabit.japanstationmap.core.data.LinePath

data class ExpressPath(
    val id: String,
    val lineId: String,
    val coordinates: List<Coordinate>,
) {
    companion object {
        fun unshared(lines: List<LinePath>): List<ExpressPath> {
            val drawn = mutableSetOf<Pair<Coordinate, Coordinate>>()
            return lines.filter { it.kind == LineKind.Shinkansen }.flatMap { line ->
                fresh(line.coordinates, drawn).mapIndexed { index, stretch ->
                    ExpressPath("${line.id} $index", line.lineId, stretch)
                }
            }
        }

        private fun fresh(
            track: List<Coordinate>,
            drawn: MutableSet<Pair<Coordinate, Coordinate>>,
        ): List<List<Coordinate>> {
            val stretches = mutableListOf<MutableList<Coordinate>>()
            var isOpen = false
            for ((start, end) in track.zipWithNext()) {
                val isNew = drawn.add(leg(start, end))
                if (isNew && isOpen) stretches.last() += end
                if (isNew && !isOpen) stretches += mutableListOf(start, end)
                isOpen = isNew
            }
            return stretches
        }

        fun leg(
            start: Coordinate,
            end: Coordinate,
        ): Pair<Coordinate, Coordinate> {
            val order = compareBy(Coordinate::longitude, Coordinate::latitude)
            return if (order.compare(start, end) <= 0) start to end else end to start
        }
    }
}

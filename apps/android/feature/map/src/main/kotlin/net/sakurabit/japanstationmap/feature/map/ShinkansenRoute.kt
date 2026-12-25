package net.sakurabit.japanstationmap.feature.map

import net.sakurabit.japanstationmap.core.data.PlanePoint

data class ShinkansenPiece(
    val lineId: String,
    val points: List<PlanePoint>,
)

object ShinkansenRoute {
    const val JOIN = 8.0
    const val STEP = 1.5
    const val SHORTEST = 24.0

    fun routes(
        pieces: List<ShinkansenPiece>,
        area: PlaneBox,
    ): List<List<PlanePoint>> =
        joined(pieces).flatMap { visible(thinned(it), area) }.filter { length(it) >= SHORTEST }

    fun joined(pieces: List<ShinkansenPiece>): List<List<PlanePoint>> {
        val found = mutableListOf<ShinkansenPiece>()
        for (piece in pieces.filter { it.points.size > 1 }) {
            val last = found.lastOrNull()
            if (last != null && continues(last, piece)) {
                found[found.lastIndex] = last.copy(points = last.points + piece.points.drop(1))
            } else {
                found += piece
            }
        }
        return found.map { it.points }
    }

    private fun continues(
        last: ShinkansenPiece,
        next: ShinkansenPiece,
    ): Boolean = last.lineId == next.lineId && distance(last.points.last(), next.points.first()) <= JOIN

    fun thinned(path: List<PlanePoint>): List<PlanePoint> {
        if (path.size <= 2) return path
        val kept = mutableListOf(path.first())
        for (point in path.subList(1, path.size - 1)) {
            if (distance(kept.last(), point) >= STEP) kept += point
        }
        return kept + path.last()
    }

    fun visible(
        path: List<PlanePoint>,
        area: PlaneBox,
    ): List<List<PlanePoint>> {
        val runs = mutableListOf<MutableList<PlanePoint>>()
        var isOpen = false
        for ((start, end) in path.zipWithNext()) {
            val touches = touches(start, end, area)
            if (touches && isOpen) runs.last() += end
            if (touches && !isOpen) runs += mutableListOf(start, end)
            isOpen = touches
        }
        return runs
    }

    fun touches(
        start: PlanePoint,
        end: PlanePoint,
        area: PlaneBox,
    ): Boolean = meets(start.x, end.x, area.left, area.right) && meets(start.y, end.y, area.top, area.bottom)

    private fun meets(
        start: Double,
        end: Double,
        low: Double,
        high: Double,
    ): Boolean = (start >= low || end >= low) && (start <= high || end <= high)

    fun beside(
        path: List<PlanePoint>,
        offset: Double,
    ): List<PlanePoint> {
        if (path.size < 2) return path
        return path.zip(LaneSpread.sides(path)) { point, side -> point - side * offset }
    }

    fun length(path: List<PlanePoint>): Double = path.zipWithNext(::distance).sum()

    fun distance(
        start: PlanePoint,
        end: PlanePoint,
    ): Double = (end - start).length

    fun passes(
        path: List<PlanePoint>,
        reach: Double,
        point: PlanePoint,
    ): Boolean {
        val around = PlaneBox(point.x - reach, point.y - reach, 2 * reach, 2 * reach)
        return path.zipWithNext().any { (start, end) ->
            touches(start, end, around) && distance(point, start, end) < reach
        }
    }

    private fun distance(
        point: PlanePoint,
        start: PlanePoint,
        end: PlanePoint,
    ): Double {
        val along = end - start
        val squared = along.x * along.x + along.y * along.y
        if (squared <= 0) return distance(point, start)
        val share = ((point.x - start.x) * along.x + (point.y - start.y) * along.y) / squared
        return distance(point, start + along * clamped(share, 0.0, 1.0))
    }
}

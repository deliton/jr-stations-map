package net.sakurabit.japanstationmap.feature.station

import kotlin.math.abs
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.sqrt
import net.sakurabit.japanstationmap.core.data.PlanePoint

data class CurveBend(val first: PlanePoint, val second: PlanePoint, val end: PlanePoint)

object TraceCurve {
    private const val SMALLEST_STEP = 0.001

    fun simplified(points: List<PlanePoint>, tolerance: Double): List<PlanePoint> {
        if (points.size <= 2) return points
        val offsets = points.subList(1, points.size - 1).map { offset(it, points.first(), points.last()) }
        val widest = offsets.max()
        if (widest <= tolerance) return listOf(points.first(), points.last())
        val corner = offsets.indexOf(widest) + 1
        val head = simplified(points.subList(0, corner + 1), tolerance)
        val tail = simplified(points.subList(corner, points.size), tolerance)
        return head.dropLast(1) + tail
    }

    fun offset(point: PlanePoint, start: PlanePoint, end: PlanePoint): Double {
        val length = distance(start, end)
        if (length <= 0) return distance(start, point)
        val cross = (end.x - start.x) * (start.y - point.y) - (start.x - point.x) * (end.y - start.y)
        return abs(cross) / length
    }

    fun distance(first: PlanePoint, second: PlanePoint): Double = hypot(second.x - first.x, second.y - first.y)

    fun distinct(points: List<PlanePoint>, gap: Double): List<PlanePoint> =
        points.fold(mutableListOf()) { kept, point ->
            if (kept.isEmpty() || distance(kept.last(), point) > gap) kept.add(point)
            kept
        }

    fun samples(points: List<PlanePoint>, step: Double): List<PlanePoint> =
        points.zipWithNext().flatMap { (start, end) ->
            val count = max(1, (distance(start, end) / step).toInt())
            (0 until count).map { between(start, end, it.toDouble() / count) }
        }

    fun bends(points: List<PlanePoint>): List<CurveBend> {
        if (points.size <= 2) return points.drop(1).map { CurveBend(it, it, it) }
        val before = mirrored(points[1], points.first())
        val after = mirrored(points[points.size - 2], points.last())
        val padded = listOf(before) + points + after
        return padded.windowed(size = 4).map(::controls)
    }

    fun mirrored(point: PlanePoint, center: PlanePoint): PlanePoint =
        PlanePoint(center.x * 2 - point.x, center.y * 2 - point.y)

    fun controls(points: List<PlanePoint>): CurveBend {
        val steps = points.zipWithNext { start, end -> max(sqrt(distance(start, end)), SMALLEST_STEP) }
        val across = along(points.map { it.x }, steps)
        val down = along(points.map { it.y }, steps)
        return CurveBend(PlanePoint(across.first, down.first), PlanePoint(across.second, down.second), points[2])
    }

    private fun along(values: List<Double>, steps: List<Double>): Pair<Double, Double> {
        val chord = values[2] - values[1]
        val entry = (values[1] - values[0]) / steps[0] - (values[2] - values[0]) / (steps[0] + steps[1])
        val exit = (values[3] - values[2]) / steps[2] - (values[3] - values[1]) / (steps[1] + steps[2])
        return Pair(values[1] + (chord + steps[1] * entry) / 3, values[2] - (chord + steps[1] * exit) / 3)
    }

    private fun between(start: PlanePoint, end: PlanePoint, fraction: Double) =
        PlanePoint(start.x + (end.x - start.x) * fraction, start.y + (end.y - start.y) * fraction)
}

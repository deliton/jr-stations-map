package net.sakurabit.japanstationmap.feature.map

import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.LaneMark
import net.sakurabit.japanstationmap.core.data.PlanePoint
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.floor
import kotlin.math.log2
import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow

data class LaneSpread(
    val spacing: Double,
) {
    private data class Stop(
        val distance: Double,
        val lane: Double,
    )

    fun following(
        scale: Double,
        latitude: Double,
    ): LaneSpread {
        if (scale <= 0 || !scale.isFinite()) return this
        val drift = abs(log2(exactSpacing(scale, latitude) / spacing))
        return if (drift < SLACK) this else at(scale, latitude)
    }

    fun apply(
        track: List<Coordinate>,
        lanes: List<LaneMark>,
    ): List<Coordinate> {
        if (track.size < 2 || lanes.isEmpty()) return track
        val tall = METERS_PER_DEGREE
        val wide = tall * cos(track.first().latitude * PI / 180)
        val points = track.map { PlanePoint(it.longitude * wide, it.latitude * tall) }
        val along = distances(points)
        val marks = stops(lanes, along)
        val cuts = cuts(along + marks.map { it.distance }, along.last())
        val middle = blend(cuts, along) { index, share -> mix(points[index], points[index + 1], share) }
        val shifts =
            blend(cuts, marks.map { it.distance }) { index, share ->
                marks[index].lane + (marks[index + 1].lane - marks[index].lane) * share
            }
        val sides = sides(middle)
        return middle.indices.map { index ->
            val moved = middle[index] + sides[index] * (shifts[index] * spacing)
            Coordinate(latitude = moved.y / tall, longitude = moved.x / wide)
        }
    }

    private fun stops(
        lanes: List<LaneMark>,
        along: List<Double>,
    ): List<Stop> {
        val total = along.last()
        val starts = lanes.map { along[min(it.start, along.size - 1)] } + total
        val changes =
            (1 until lanes.size).flatMap { index ->
                val before = max(starts[index] - spacing * REACH, (starts[index - 1] + starts[index]) / 2)
                val after = min(starts[index] + spacing * REACH, (starts[index] + starts[index + 1]) / 2)
                listOf(Stop(before, lanes[index - 1].lane), Stop(after, lanes[index].lane))
            }
        return listOf(Stop(0.0, lanes.first().lane)) + changes + Stop(total, lanes.last().lane)
    }

    companion object {
        const val REACH = 10.0
        const val TIGHTEST = 0.5
        const val SHORTEST = 0.5
        const val SLACK = 0.2
        const val STEPS = 4.0

        fun at(
            scale: Double,
            latitude: Double,
        ): LaneSpread = LaneSpread(2.0.pow(floor(log2(exactSpacing(scale, latitude)) * STEPS + 0.5) / STEPS))

        fun exactSpacing(
            scale: Double,
            latitude: Double,
        ): Double =
            360 * METERS_PER_DEGREE * cos(latitude * PI / 180) / scale * LineWeight.at(scale, latitude).lane

        fun distances(points: List<PlanePoint>): List<Double> =
            points.zipWithNext().runningFold(0.0) { walked, (start, end) -> walked + (end - start).length }

        fun cuts(
            distances: List<Double>,
            total: Double,
        ): List<Double> {
            val kept = mutableListOf(0.0)
            for (distance in distances.filter { it > SHORTEST && it < total - SHORTEST }.sorted()) {
                if (distance - kept.last() > SHORTEST) kept += distance
            }
            return kept + total
        }

        fun <Value> blend(
            cuts: List<Double>,
            along: List<Double>,
            mix: (Int, Double) -> Value,
        ): List<Value> {
            var index = 0
            return cuts.map { cut ->
                while (index < along.size - 2 && along[index + 1] < cut) index += 1
                val length = along[index + 1] - along[index]
                mix(index, if (length > 0) clamped((cut - along[index]) / length, 0.0, 1.0) else 0.0)
            }
        }

        fun sides(points: List<PlanePoint>): List<PlanePoint> {
            val headings = points.zipWithNext { start, end -> unit(end - start) }
            return points.indices.map { index ->
                val before = headings[max(0, index - 1)]
                val after = headings[min(headings.size - 1, index)]
                val middle = unit(before + after)
                PlanePoint(middle.y, -middle.x) / max(TIGHTEST, middle.x * before.x + middle.y * before.y)
            }
        }

        fun mix(
            start: PlanePoint,
            end: PlanePoint,
            share: Double,
        ): PlanePoint = start + (end - start) * share

        private fun unit(offset: PlanePoint): PlanePoint {
            val size = offset.length
            return if (size > 0) offset / size else offset
        }
    }
}

package net.sakurabit.japanstationmap.feature.map

import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.LineDetail
import net.sakurabit.japanstationmap.core.data.PlanePoint
import kotlin.math.PI
import kotlin.math.ceil
import kotlin.math.cos
import kotlin.math.max

data class Shade(
    val color: Tint,
    val location: Double,
)

data class ShadedPiece(
    val color: Tint,
    val track: List<Coordinate>,
)

data class LineWave(
    val halfKilometers: Double,
) {
    fun share(place: PlanePoint): Double {
        val turn = (place - lightest) * (PI / halfKilometers)
        return 0.5 - 0.5 * cos(turn.x) * cos(turn.y)
    }

    fun shades(
        track: List<Coordinate>,
        tone: (Double) -> Tint,
    ): List<Shade> {
        if (track.size < 2) return emptyList()
        val points = track.map(::kilometers)
        val along = LaneSpread.distances(points)
        val total = along.last()
        if (total <= 0) return emptyList()
        val count = max(1, ceil(total / halfKilometers * STEPS).toInt())
        val cuts = (0..count).map { it.toDouble() / count * total }
        val places =
            LaneSpread.blend(cuts, along) { index, share -> LaneSpread.mix(points[index], points[index + 1], share) }
        return cuts.zip(places) { cut, place -> Shade(tone(share(place)), cut / total) }
    }

    companion object {
        const val STEPS = 4.0
        private val latitudeScale = cos(36 * PI / 180)
        val lightest = kilometers(StationMapDefaults.start.center)

        fun fitting(detail: LineDetail): LineWave? =
            when (detail) {
                LineDetail.Near -> LineWave(6.0)
                LineDetail.Close -> LineWave(40.0)
                LineDetail.Overview -> null
            }

        fun kilometers(place: Coordinate): PlanePoint =
            PlanePoint(place.longitude * latitudeScale, place.latitude) * (METERS_PER_DEGREE / 1000)
    }
}

object ShadedTrack {
    const val FINENESS = 4

    fun pieces(
        track: List<Coordinate>,
        shades: List<Shade>,
        plain: Tint,
    ): List<ShadedPiece> {
        if (shades.size < 2) return listOf(ShadedPiece(plain, track))
        val points = track.map { PlanePoint(it.longitude, it.latitude) }
        val along = LaneSpread.distances(points.zip(track) { _, place -> LineWave.kilometers(place) })
        val total = along.last()
        val steps =
            shades.zipWithNext().flatMap { (start, end) ->
                (0 until FINENESS).map { step -> step(start, end, step) }
            }
        val cuts = steps.map { it.location * total } + total
        val ends = LaneSpread.blend(cuts, along) { index, share -> index to share }
        return steps.indices.map { index ->
            ShadedPiece(steps[index].color, stretch(points, ends[index], ends[index + 1]))
        }
    }

    private fun step(
        start: Shade,
        end: Shade,
        step: Int,
    ): Shade {
        val width = end.location - start.location
        return Shade(
            start.color.mixed(end.color, (step + 0.5) / FINENESS),
            start.location + width * step / FINENESS,
        )
    }

    private fun stretch(
        points: List<PlanePoint>,
        from: Pair<Int, Double>,
        to: Pair<Int, Double>,
    ): List<Coordinate> {
        val between = points.subList(from.first + 1, max(from.first + 1, to.first + 1))
        return (listOf(place(points, from)) + between + place(points, to)).map { Coordinate(it.y, it.x) }
    }

    private fun place(
        points: List<PlanePoint>,
        at: Pair<Int, Double>,
    ): PlanePoint = LaneSpread.mix(points[at.first], points[at.first + 1], at.second)
}

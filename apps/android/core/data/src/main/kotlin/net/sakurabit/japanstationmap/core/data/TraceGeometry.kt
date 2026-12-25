package net.sakurabit.japanstationmap.core.data

import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.hypot

data class TraceHit(val distance: Double, val segment: Int, val fraction: Double) {
    fun isBefore(other: TraceHit): Boolean =
        segment < other.segment || (segment == other.segment && fraction <= other.fraction)
}

data class TraceAnchor(val piece: List<Coordinate>, val hit: TraceHit)

object TraceGeometry {
    const val NEAR = 400.0
    const val CLOSED_GAP = 1_000.0
    const val METERS_PER_DEGREE = 111_320.0

    val head = TraceHit(distance = 0.0, segment = 0, fraction = 0.0)

    fun tail(piece: List<Coordinate>): TraceHit = TraceHit(distance = 0.0, segment = piece.size - 2, fraction = 1.0)

    fun pieces(encoded: List<String>): List<List<Coordinate>> =
        encoded.map(EncodedPolyline::decode).filter { it.size > 1 }

    fun segmentHits(point: Coordinate, piece: List<Coordinate>): List<TraceHit> {
        val scale = cos(point.latitude * PI / 180) * METERS_PER_DEGREE
        return List(maxOf(piece.size - 1, 0)) { index ->
            val startEast = (piece[index].longitude - point.longitude) * scale
            val startNorth = (piece[index].latitude - point.latitude) * METERS_PER_DEGREE
            val deltaEast = (piece[index + 1].longitude - point.longitude) * scale - startEast
            val deltaNorth = (piece[index + 1].latitude - point.latitude) * METERS_PER_DEGREE - startNorth
            val squared = deltaEast * deltaEast + deltaNorth * deltaNorth
            val along = -(startEast * deltaEast + startNorth * deltaNorth)
            val fraction = if (squared == 0.0) 0.0 else (along / squared).coerceIn(0.0, 1.0)
            val distance = hypot(startEast + fraction * deltaEast, startNorth + fraction * deltaNorth)
            TraceHit(distance, index, fraction)
        }
    }

    fun project(point: Coordinate, piece: List<Coordinate>): TraceHit =
        segmentHits(point, piece).minByOrNull { it.distance } ?: TraceHit(Double.POSITIVE_INFINITY, 0, 0.0)

    fun hits(point: Coordinate, piece: List<Coordinate>): List<TraceHit> {
        val closest = mutableListOf<TraceHit>()
        var run: TraceHit? = null
        for (hit in segmentHits(point, piece)) {
            val best = run
            if (hit.distance > NEAR) {
                best?.let(closest::add)
                run = null
            } else if (best == null || hit.distance < best.distance) {
                run = hit
            }
        }
        run?.let(closest::add)
        return closest
    }

    fun point(piece: List<Coordinate>, at: TraceHit): Coordinate {
        val start = piece[at.segment]
        val end = piece[at.segment + 1]
        return Coordinate(
            latitude = start.latitude + (end.latitude - start.latitude) * at.fraction,
            longitude = start.longitude + (end.longitude - start.longitude) * at.fraction,
        )
    }

    fun slice(piece: List<Coordinate>, from: TraceHit, to: TraceHit): List<Coordinate> {
        val middle =
            if (from.isBefore(to)) {
                piece.subList(from.segment + 1, to.segment + 1)
            } else {
                piece.subList(to.segment + 1, from.segment + 1).asReversed()
            }
        return listOf(point(piece, from)) + middle + point(piece, to)
    }

    fun routes(piece: List<Coordinate>, from: TraceHit, to: TraceHit): List<List<Coordinate>> {
        val direct = slice(piece, from, to)
        if (piece.first().meters(piece.last()) > CLOSED_GAP) return listOf(direct)
        val around =
            if (from.isBefore(to)) {
                slice(piece, from, head) + slice(piece, tail(piece), to)
            } else {
                slice(piece, from, tail(piece)) + slice(piece, head, to)
            }
        return listOf(direct, around)
    }

    fun length(path: List<Coordinate>): Double {
        var total = 0.0
        for (index in 1 until path.size) {
            total += path[index - 1].meters(path[index])
        }
        return total
    }

    fun span(from: Coordinate, to: Coordinate, pieces: List<List<Coordinate>>): List<Coordinate>? =
        pieces.flatMap { piece -> spans(from, to, piece) }.minByOrNull { it.first }?.second

    private fun spans(from: Coordinate, to: Coordinate, piece: List<Coordinate>): List<Pair<Double, List<Coordinate>>> {
        val starts = hits(from, piece)
        val ends = if (starts.isEmpty()) starts else hits(to, piece)
        return starts.flatMap { first ->
            ends.flatMap { last ->
                routes(piece, first, last).map { path -> first.distance + last.distance + length(path) to path }
            }
        }
    }

    fun nearest(point: Coordinate, pieces: List<List<Coordinate>>): TraceAnchor? =
        pieces.map { TraceAnchor(it, project(point, it)) }
            .filter { it.hit.distance <= NEAR }
            .minByOrNull { it.hit.distance }

    fun tip(piece: List<Coordinate>, toward: Coordinate): TraceHit =
        if (toward.meters(piece.first()) <= toward.meters(piece.last())) head else tail(piece)

    fun join(leaving: TraceAnchor, arriving: TraceAnchor, toward: Coordinate): List<Coordinate> {
        val entry = tip(arriving.piece, toward)
        val exit = project(point(arriving.piece, entry), leaving.piece)
        return slice(leaving.piece, leaving.hit, exit) + slice(arriving.piece, entry, arriving.hit)
    }

    fun bridge(from: Coordinate, to: Coordinate, pieces: List<List<Coordinate>>): List<Coordinate>? {
        val first = nearest(from, pieces) ?: return null
        val last = nearest(to, pieces) ?: return null
        val forward = join(first, last, from)
        val backward = join(last, first, to).reversed()
        return if (length(backward) < length(forward)) backward else forward
    }
}

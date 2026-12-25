package net.sakurabit.japanstationmap.core.data

import kotlin.math.PI
import kotlin.math.asinh
import kotlin.math.cos
import kotlin.math.sin
import kotlin.math.sqrt
import kotlin.math.tan

object StationDensity {
    const val SPACING = 30.0
    const val TAG_SPACING = 90.0
    val step = sqrt(2.0)

    fun scale(region: MapRegion, width: Double): Double = width * 360 / region.longitudeSpan

    fun scale(from: Coordinate, to: Coordinate, apart: Double): Double? =
        distance(from, to).takeIf { it > 0 }?.let { apart / it }

    fun distance(start: Coordinate, end: Coordinate): Double {
        val first = position(start)
        val last = position(end)
        return sqrt(square(last.x - first.x, last.y - first.y))
    }

    fun position(place: Coordinate): PlanePoint {
        val latitude = place.latitude * PI / 180
        return PlanePoint(place.longitude / 360 + 0.5, 0.5 - asinh(tan(latitude)) / (2 * PI))
    }

    fun turned(way: PlanePoint, by: Double): PlanePoint {
        val turn = by * PI / 180
        return PlanePoint(way.x * cos(turn) + way.y * sin(turn), way.y * cos(turn) - way.x * sin(turn))
    }

    fun clearances(ranked: List<Coordinate>): List<Double> {
        val points = ranked.map(::position)
        val squares = ArrayList<Double>(points.size)
        val westToEast = ArrayList<Int>(points.size)
        for ((index, point) in points.withIndex()) {
            val place = slot(point.x, westToEast, points)
            val eastern = (place until westToEast.size).asSequence().map(westToEast::get)
            val western = (place - 1 downTo 0).asSequence().map(westToEast::get)
            val east = nearest(point, eastern.map { points[it] to squares[it] }, Double.POSITIVE_INFINITY)
            squares += nearest(point, western.map { points[it] to squares[it] }, east)
            westToEast.add(place, index)
        }
        return squares.map(::sqrt)
    }

    private fun slot(longitude: Double, order: List<Int>, points: List<PlanePoint>): Int {
        var low = 0
        var high = order.size
        while (low < high) {
            val middle = (low + high) / 2
            if (points[order[middle]].x < longitude) low = middle + 1 else high = middle
        }
        return low
    }

    private fun nearest(point: PlanePoint, others: Sequence<Pair<PlanePoint, Double>>, limit: Double): Double {
        var nearest = limit
        for ((other, clearance) in others) {
            val east = other.x - point.x
            if (east * east >= nearest) break
            val square = square(east, other.y - point.y)
            if (square < nearest && square < clearance) nearest = square
        }
        return nearest
    }

    private fun square(x: Double, y: Double): Double = x * x + y * y
}

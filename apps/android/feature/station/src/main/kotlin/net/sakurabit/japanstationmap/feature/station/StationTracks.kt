package net.sakurabit.japanstationmap.feature.station

import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.LineSummary
import net.sakurabit.japanstationmap.core.data.MapScale
import net.sakurabit.japanstationmap.core.data.StationDetail
import net.sakurabit.japanstationmap.core.data.StationStore
import net.sakurabit.japanstationmap.core.data.TraceGeometry

data class StationTrack(val id: String, val line: LineSummary, val points: List<Coordinate>)

object StationTracks {
    const val REACH = 10_500.0

    suspend fun load(detail: StationDetail, store: StationStore): List<StationTrack> =
        detail.lines.mapNotNull { store.line(it.id) }.flatMap { profile ->
            near(detail.summary.coordinate, profile.line, TraceGeometry.pieces(profile.shape))
        }

    fun near(station: Coordinate, line: LineSummary, shape: List<List<Coordinate>>): List<StationTrack> =
        shape.flatMap { clipped(it, station) }.mapIndexed { index, points ->
            StationTrack(id = "${line.id} $index", line = line, points = points)
        }

    fun clipped(piece: List<Coordinate>, station: Coordinate): List<List<Coordinate>> {
        val runs = mutableListOf<MutableList<Coordinate>>()
        var isInside = false
        for ((start, end) in piece.zipWithNext()) {
            val passes = passes(start, end, station)
            when {
                passes && isInside -> runs.last().add(end)
                passes -> runs.add(mutableListOf(start, end))
            }
            isInside = passes
        }
        return runs
    }

    fun passes(start: Coordinate, end: Coordinate, station: Coordinate): Boolean {
        val scale = MapScale(origin = station, metersPerPoint = 1.0)
        val first = scale.offset(start)
        val second = scale.offset(end)
        return reaches(first.width, second.width) && reaches(first.height, second.height)
    }

    private fun reaches(first: Double, second: Double): Boolean =
        minOf(first, second) <= REACH && maxOf(first, second) >= -REACH
}

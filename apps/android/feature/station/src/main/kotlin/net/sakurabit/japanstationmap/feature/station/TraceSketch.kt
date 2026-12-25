package net.sakurabit.japanstationmap.feature.station

import net.sakurabit.japanstationmap.core.data.LineTrace
import net.sakurabit.japanstationmap.core.data.LocalizedText
import net.sakurabit.japanstationmap.core.data.PlanePoint
import net.sakurabit.japanstationmap.core.data.TraceFrame
import net.sakurabit.japanstationmap.core.data.TraceRun

data class TraceMark(val name: LocalizedText, val point: PlanePoint, val isMain: Boolean) {
    val radius: Double get() = if (isMain) MAIN_RADIUS else BRANCH_RADIUS

    val ring: PlaneBox
        get() {
            val reach = radius + TraceSketch.RING_WIDTH / 2
            return PlaneBox(point.x - reach, point.y - reach, reach * 2, reach * 2)
        }

    private companion object {
        const val MAIN_RADIUS = 5.0
        const val BRANCH_RADIUS = 4.0
    }
}

data class TraceSketch(
    val paths: List<List<PlanePoint>>,
    val nearby: List<List<PlanePoint>>,
    val dots: List<PlanePoint>,
    val dotRadius: Double?,
    val marks: List<TraceMark>,
) {
    companion object {
        const val LINE_WIDTH = 5.0
        const val RING_WIDTH = 2.5
        private const val DOT_SHARE = 0.22
        private const val SMALLEST_DOT = 1.1
        private const val LARGEST_DOT = 1.7
        private const val MARK_GAP = 14.0
        private const val STATION_GAP = 9.0
        private const val LINE_TOLERANCE = 0.5
        private const val NETWORK_TOLERANCE = 0.4
        private const val POINT_GAP = 0.2

        fun of(trace: LineTrace, frame: TraceFrame): TraceSketch = TraceSketch(
            paths = trace.runs.map { path(it, frame) }.filter { it.size > 1 },
            nearby = trace.nearby.map { TraceCurve.simplified(it.map(frame::point), NETWORK_TOLERANCE) },
            dots = trace.stations.map(frame::point),
            dotRadius = dotRadius(trace, frame),
            marks = marks(trace, frame),
        )

        private fun path(run: TraceRun, frame: TraceFrame): List<PlanePoint> {
            val points = (run.legs + listOfNotNull(run.closing)).flatMap { leg ->
                TraceCurve.simplified(leg.points.map(frame::point), LINE_TOLERANCE)
            }
            return TraceCurve.distinct(points, POINT_GAP)
        }

        private fun dotRadius(trace: LineTrace, frame: TraceFrame): Double? {
            val gaps = trace.runs
                .flatMap { run -> run.dots.map(frame::point).zipWithNext(TraceCurve::distance) }
                .sorted()
            if (gaps.isEmpty()) return null
            return minOf(gaps[gaps.size / 4] * DOT_SHARE, LARGEST_DOT).takeIf { it >= SMALLEST_DOT }
        }

        private fun marks(trace: LineTrace, frame: TraceFrame): List<TraceMark> {
            val mainStations = trace.runs.firstOrNull()?.dots.orEmpty().map(frame::point)
            return trace.ends.fold(mutableListOf()) { marks, end ->
                val point = frame.point(end.point)
                val isClear = isClear(point, marks.map { it.point }, MARK_GAP) &&
                    isClear(point, mainStations, STATION_GAP)
                if (end.isMain || isClear) marks.add(TraceMark(end.station.name, point, end.isMain))
                marks
            }
        }

        private fun isClear(point: PlanePoint, others: List<PlanePoint>, gap: Double): Boolean =
            others.all { TraceCurve.distance(it, point) >= gap }
    }
}

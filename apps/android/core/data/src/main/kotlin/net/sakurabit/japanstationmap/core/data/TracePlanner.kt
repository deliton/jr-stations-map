package net.sakurabit.japanstationmap.core.data

enum class TraceLegKind {
    Own,
    Borrowed,
    Bridged,
    Straight,
}

data class TraceLeg(val kind: TraceLegKind, val points: List<Coordinate>)

data class TraceRun(val stations: List<StationSummary>, val legs: List<TraceLeg>, val closing: TraceLeg? = null) {
    val dots: List<Coordinate> =
        if (legs.isEmpty()) {
            stations.map { it.coordinate }
        } else {
            legs.mapNotNull { it.points.firstOrNull() } + listOfNotNull(legs.last().points.lastOrNull())
        }

    val points: List<Coordinate>
        get() = (legs + listOfNotNull(closing)).flatMap { it.points }
}

typealias Borrow = (StationSummary, StationSummary) -> List<List<Coordinate>>

object TracePlanner {
    const val LONGEST_DETOUR = 2.0
    const val LOOP_STATIONS = 8
    const val MAIN_REACH = 0.5
    const val BRANCH_REACH = 1.0

    fun leg(
        from: StationSummary,
        to: StationSummary,
        own: List<List<Coordinate>>,
        borrow: Borrow,
    ): TraceLeg {
        val start = from.coordinate
        val end = to.coordinate
        TraceGeometry.span(start, end, own)?.let { return track(TraceLegKind.Own, it) }
        val borrowed = borrow(from, to)
        TraceGeometry.span(start, end, borrowed)?.let { return track(TraceLegKind.Borrowed, it) }
        TraceGeometry.bridge(start, end, own)?.let { return track(TraceLegKind.Bridged, it) }
        return TraceGeometry.bridge(start, end, own + borrowed)
            ?.takeIf { TraceGeometry.length(it) <= LONGEST_DETOUR * start.meters(end) }
            ?.let { track(TraceLegKind.Bridged, it) }
            ?: TraceLeg(TraceLegKind.Straight, listOf(start, end))
    }

    private fun track(kind: TraceLegKind, path: List<Coordinate>): TraceLeg = TraceLeg(kind, TraceSpikes.removed(path))

    fun run(
        stations: List<StationSummary>,
        own: List<List<Coordinate>>,
        canClose: Boolean = true,
        borrow: Borrow,
    ): TraceRun {
        val run = TraceRun(stations, stations.zipWithNext { start, end -> leg(start, end, own, borrow) })
        if (!canClose || !isLoop(run)) return run
        return run.copy(closing = leg(stations.last(), stations.first(), own, borrow))
    }

    fun isLoop(run: TraceRun): Boolean {
        if (run.stations.size < LOOP_STATIONS) return false
        val longest = run.legs.maxOfOrNull { TraceGeometry.length(it.points) } ?: 0.0
        return run.stations.first().coordinate.meters(run.stations.last().coordinate) <= longest
    }

    fun stationRuns(profile: LineProfile): List<List<List<StationSummary>>> {
        val stations = profile.stops.map { it.station }
        return LineLayout.groups(profile).map { group ->
            val junction = stations.firstOrNull { it.id == group.stops.first().leaves }
            val rejoined = stations.firstOrNull { it.id == group.stops.first().rejoins }
            val reach = if (junction == null) MAIN_REACH else BRANCH_REACH
            chains(listOfNotNull(junction) + group.stops.map { it.station } + listOfNotNull(rejoined), reach)
        }
    }

    fun chains(stations: List<StationSummary>, reach: Double): List<List<StationSummary>> {
        val chains = mutableListOf<MutableList<StationSummary>>()
        val placed = mutableListOf<StationSummary>()
        for (station in stations) {
            val gap = { other: StationSummary -> other.coordinate.meters(station.coordinate) }
            val nearest = placed.minByOrNull(gap)
            if (nearest == null) {
                chains += mutableListOf(station)
            } else if (gap(nearest) < gap(placed.last()) * reach) {
                chains += mutableListOf(nearest, station)
            } else {
                chains.last() += station
            }
            placed += station
        }
        return chains
    }
}

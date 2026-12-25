package net.sakurabit.japanstationmap.core.data

data class TraceEnd(val station: StationSummary, val point: Coordinate, val isMain: Boolean)

data class LineTrace(val runs: List<TraceRun> = emptyList(), val nearby: List<List<Coordinate>> = emptyList()) {
    val paths: List<List<Coordinate>>
        get() = runs.map { it.points }.filter { it.size > 1 }

    val stations: List<Coordinate>
        get() = runs.flatMap { it.dots }

    val area: TraceArea?
        get() = TraceArea.of(paths.flatten() + stations)

    val ends: List<TraceEnd>
        get() = runs.indices.flatMap { index ->
            val run = runs[index]
            val others = runs.filterIndexed { other, _ -> other != index }.flatMap { it.stations }.map { it.id }.toSet()
            val tips = buildList {
                if (run.stations.isNotEmpty()) add(run.stations.first() to run.dots.first())
                if (run.closing == null && run.stations.size > 1) add(run.stations.last() to run.dots.last())
            }
            tips.filter { (station, _) -> index == 0 || station.id !in others }
                .map { (station, point) -> TraceEnd(station, point, isMain = index == 0) }
        }

    val usesShape: Boolean
        get() = nearby.isNotEmpty() || runs.any { run -> run.legs.any { it.kind != TraceLegKind.Straight } }

    companion object {
        fun plan(profile: LineProfile, own: List<List<Coordinate>>, borrow: Borrow): LineTrace {
            val groups = TracePlanner.stationRuns(profile).mapIndexed { index, group ->
                group.map { TracePlanner.run(it, own, canClose = index == 0, borrow = borrow) }
            }
            return LineTrace(TraceLinker.linked(groups) { start, end -> TracePlanner.leg(start, end, own, borrow) })
        }
    }
}

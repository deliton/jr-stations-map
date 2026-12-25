package net.sakurabit.japanstationmap.core.data

typealias Track = (StationSummary, StationSummary) -> TraceLeg

object TraceLinker {
    const val REACH = 3.0
    const val LONGEST_DETOUR = 1.2

    private data class Target(val group: Int, val station: StationSummary)

    private data class Link(val run: TraceRun, val group: Int)

    fun linked(groups: List<List<TraceRun>>, track: Track): List<TraceRun> {
        val linked = groups.map { it.toMutableList() }
        val met = mutableSetOf<Set<Int>>()
        val main = groups.firstOrNull().orEmpty().flatMap { it.stations }.map { it.id }.toSet()
        for (index in 1 until linked.size) {
            for (position in openRuns(linked[index]).filter { !endsIn(main, linked[index][it]) }) {
                val others = (1 until linked.size).filter { it != index && setOf(index, it) !in met }
                val link = link(linked[index][position], targets(linked, others, main), track) ?: continue
                linked[index][position] = link.run
                met += setOf(index, link.group)
            }
        }
        return linked.flatten()
    }

    private fun targets(groups: List<List<TraceRun>>, others: List<Int>, main: Set<String>): List<Target> =
        others.flatMap { other ->
            groups[other].flatMap { it.stations }.filter { it.id !in main }.map { Target(other, it) }
        }

    private fun endsIn(stations: Set<String>, run: TraceRun): Boolean =
        run.stations.size > 1 && run.stations.last().id in stations

    private fun openRuns(runs: List<TraceRun>): List<Int> =
        runs.indices.filter { index ->
            val end = runs[index].stations.lastOrNull()?.id
            runs.none { it.stations.firstOrNull()?.id == end }
        }

    private fun link(run: TraceRun, targets: List<Target>, track: Track): Link? {
        val last = run.legs.lastOrNull() ?: return null
        val end = run.stations.last()
        val target = targets.minByOrNull { end.coordinate.meters(it.station.coordinate) } ?: return null
        val distance = end.coordinate.meters(target.station.coordinate)
        if (distance > REACH * TraceGeometry.length(last.points)) return null
        val leg = track(end, target.station)
        if (leg.kind == TraceLegKind.Straight) return null
        if (TraceGeometry.length(leg.points) > LONGEST_DETOUR * distance) return null
        return Link(TraceRun(run.stations + target.station, run.legs + leg), target.group)
    }
}

import Foundation

enum TraceLinker {
    typealias Track = (StationSummary, StationSummary) throws -> TraceLeg
    typealias Target = (group: Int, station: StationSummary)

    static let reach = 3.0
    static let longestDetour = 1.2

    static func linked(_ groups: [[TraceRun]], by track: Track) rethrows -> [TraceRun] {
        var groups = groups
        var met: Set<Set<Int>> = []
        let main = Set((groups.first ?? []).flatMap(\.stations).map(\.id))
        for index in groups.indices.dropFirst() {
            for position in openRuns(of: groups[index]) where !ends(groups[index][position], in: main) {
                let others = groups.indices.dropFirst().filter { $0 != index && !met.contains([index, $0]) }
                let targets: [Target] = others.flatMap { other in
                    let free = groups[other].flatMap(\.stations).filter { !main.contains($0.id) }
                    return free.map { (group: other, station: $0) }
                }
                if let link = try link(groups[index][position], to: targets, by: track) {
                    groups[index][position] = link.run
                    met.insert([index, link.group])
                }
            }
        }
        return groups.flatMap { $0 }
    }

    static func ends(_ run: TraceRun, in stations: Set<String>) -> Bool {
        run.stations.count > 1 && run.stations.last.map { stations.contains($0.id) } == true
    }

    static func openRuns(of runs: [TraceRun]) -> [Int] {
        runs.indices.filter { index in
            let end = runs[index].stations.last?.id
            return !runs.contains { $0.stations.first?.id == end }
        }
    }

    static func link(_ run: TraceRun, to targets: [Target], by track: Track) rethrows -> (run: TraceRun, group: Int)? {
        guard let end = run.stations.last, let last = run.legs.last else { return nil }
        let gap = { (station: StationSummary) in end.coordinate.meters(to: station.coordinate) }
        guard let target = targets.min(by: { gap($0.station) < gap($1.station) }) else { return nil }
        let distance = gap(target.station)
        guard distance <= reach * TraceGeometry.length(last.points) else { return nil }
        let leg = try track(end, target.station)
        guard leg.kind != .straight, TraceGeometry.length(leg.points) <= longestDetour * distance else { return nil }
        return (TraceRun(stations: run.stations + [target.station], legs: run.legs + [leg]), target.group)
    }
}

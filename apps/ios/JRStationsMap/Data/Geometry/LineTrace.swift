import Foundation

struct TraceEnd: Hashable {
    let station: StationSummary
    let point: Coordinate
    let isMain: Bool
}

struct LineTrace: Hashable {
    var runs: [TraceRun] = []
    var nearby: [[Coordinate]] = []

    static func plan(_ profile: LineProfile, own: [[Coordinate]], borrow: TracePlanner.Borrow) rethrows -> LineTrace {
        let groups = try TracePlanner.stationRuns(of: profile).enumerated().map { index, group in
            try group.map { try TracePlanner.run($0, own: own, canClose: index == 0, borrow: borrow) }
        }
        let runs = try TraceLinker.linked(groups) { try TracePlanner.leg(from: $0, to: $1, own: own, borrow: borrow) }
        return LineTrace(runs: runs)
    }

    var paths: [[Coordinate]] {
        runs.map(\.points).filter { $0.count > 1 }
    }

    var stations: [Coordinate] {
        runs.flatMap(\.dots)
    }

    var area: TraceArea? {
        TraceArea(paths.flatMap { $0 } + stations)
    }

    var ends: [TraceEnd] {
        runs.indices.flatMap { index in
            let run = runs[index]
            let others = runs.indices.filter { $0 != index }.flatMap { runs[$0].stations }.map(\.id)
            let isOpen = { (station: StationSummary) in index == 0 || !others.contains(station.id) }
            var ends: [TraceEnd] = []
            if let station = run.stations.first, let point = run.dots.first, isOpen(station) {
                ends.append(TraceEnd(station: station, point: point, isMain: index == 0))
            }
            guard run.closing == nil, run.stations.count > 1 else { return ends }
            if let station = run.stations.last, let point = run.dots.last, isOpen(station) {
                ends.append(TraceEnd(station: station, point: point, isMain: index == 0))
            }
            return ends
        }
    }

    var usesShape: Bool {
        !nearby.isEmpty || runs.contains { run in run.legs.contains { $0.kind != .straight } }
    }
}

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
        let runs = try TracePlanner.stationRuns(of: profile).map { try TracePlanner.run($0, own: own, borrow: borrow) }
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
            let before = runs[..<index].flatMap(\.stations).map(\.id)
            let onward = runs[(index + 1)...].compactMap(\.stations.first?.id)
            var ends: [TraceEnd] = []
            if let station = run.stations.first, let point = run.dots.first, !before.contains(station.id) {
                ends.append(TraceEnd(station: station, point: point, isMain: index == 0))
            }
            guard run.closing == nil, run.stations.count > 1 else { return ends }
            if let station = run.stations.last, let point = run.dots.last, index == 0 || !onward.contains(station.id) {
                ends.append(TraceEnd(station: station, point: point, isMain: index == 0))
            }
            return ends
        }
    }

    var usesShape: Bool {
        !nearby.isEmpty || runs.contains { run in run.legs.contains { $0.kind != .straight } }
    }
}

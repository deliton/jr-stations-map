import Foundation

struct LineTrace: Hashable {
    var runs: [TraceRun] = []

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

    var ends: [Coordinate] {
        [runs.first?.dots.first, runs.first?.dots.last].compactMap { $0 }
    }

    var usesShape: Bool {
        runs.contains { run in run.legs.contains { $0.kind != .straight } }
    }
}

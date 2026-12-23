import Foundation

enum TraceLegKind: Hashable {
    case own
    case borrowed
    case bridged
    case straight
}

struct TraceLeg: Hashable {
    let kind: TraceLegKind
    let points: [Coordinate]
}

struct TraceRun: Hashable {
    let stations: [StationSummary]
    let legs: [TraceLeg]
    let dots: [Coordinate]
    var closing: TraceLeg?

    init(stations: [StationSummary], legs: [TraceLeg]) {
        self.stations = stations
        self.legs = legs
        let last = [legs.last?.points.last].compactMap { $0 }
        dots = legs.isEmpty ? stations.map(\.coordinate) : legs.compactMap(\.points.first) + last
    }

    var points: [Coordinate] {
        (legs + [closing].compactMap { $0 }).flatMap(\.points)
    }
}

enum TracePlanner {
    typealias Borrow = (StationSummary, StationSummary) throws -> [[Coordinate]]

    static let longestDetour = 2.0
    static let loopStations = 8
    static let mainReach = 0.5
    static let branchReach = 1.0

    static func leg(
        from start: StationSummary, to end: StationSummary, own: [[Coordinate]], borrow: Borrow
    ) rethrows -> TraceLeg {
        let first = start.coordinate
        let last = end.coordinate
        if let path = TraceGeometry.span(from: first, to: last, in: own) {
            return track(.own, path)
        }
        let borrowed = try borrow(start, end)
        if let path = TraceGeometry.span(from: first, to: last, in: borrowed) {
            return track(.borrowed, path)
        }
        if let path = TraceGeometry.bridge(from: first, to: last, in: own) {
            return track(.bridged, path)
        }
        if let path = TraceGeometry.bridge(from: first, to: last, in: own + borrowed),
            TraceGeometry.length(path) <= longestDetour * first.meters(to: last)
        {
            return track(.bridged, path)
        }
        return TraceLeg(kind: .straight, points: [first, last])
    }

    static func track(_ kind: TraceLegKind, _ path: [Coordinate]) -> TraceLeg {
        TraceLeg(kind: kind, points: TraceGeometry.withoutSpikes(path))
    }

    static func run(
        _ stations: [StationSummary], own: [[Coordinate]], canClose: Bool = true, borrow: Borrow
    ) rethrows -> TraceRun {
        let legs = try zip(stations, stations.dropFirst()).map { try leg(from: $0, to: $1, own: own, borrow: borrow) }
        var run = TraceRun(stations: stations, legs: legs)
        if canClose, isLoop(run), let start = stations.first, let end = stations.last {
            run.closing = try leg(from: end, to: start, own: own, borrow: borrow)
        }
        return run
    }

    static func isLoop(_ run: TraceRun) -> Bool {
        guard run.stations.count >= loopStations, let start = run.stations.first, let end = run.stations.last else {
            return false
        }
        let longest = run.legs.map { TraceGeometry.length($0.points) }.reduce(0, max)
        return start.coordinate.meters(to: end.coordinate) <= longest
    }

    static func stationRuns(of profile: LineProfile) -> [[[StationSummary]]] {
        let stations = profile.stops.map(\.station)
        return LineLayout.groups(of: profile).map { group in
            let junction = stations.filter { $0.id == group.stops.first?.leaves }.prefix(1)
            let rejoined = stations.filter { $0.id == group.stops.first?.rejoins }.prefix(1)
            let reach = junction.isEmpty ? mainReach : branchReach
            return chains(junction + group.stops.map(\.station) + rejoined, reach: reach)
        }
    }

    static func chains(_ stations: [StationSummary], reach: Double) -> [[StationSummary]] {
        var chains: [[StationSummary]] = []
        var placed: [StationSummary] = []
        for station in stations {
            let gap = { (other: StationSummary) in other.coordinate.meters(to: station.coordinate) }
            if let previous = placed.last, let nearest = placed.min(by: { gap($0) < gap($1) }) {
                if gap(nearest) < gap(previous) * reach {
                    chains.append([nearest, station])
                } else {
                    chains[chains.count - 1].append(station)
                }
            } else {
                chains.append([station])
            }
            placed.append(station)
        }
        return chains
    }
}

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
    let legs: [TraceLeg]
    let dots: [Coordinate]

    var points: [Coordinate] {
        legs.flatMap(\.points)
    }
}

enum TracePlanner {
    typealias Borrow = (StationSummary, StationSummary) throws -> [[Coordinate]]

    static func leg(
        from start: StationSummary, to end: StationSummary, own: [[Coordinate]], borrow: Borrow
    ) rethrows -> TraceLeg {
        let first = start.coordinate
        let last = end.coordinate
        if let path = TraceGeometry.span(from: first, to: last, in: own) {
            return TraceLeg(kind: .own, points: path)
        }
        let borrowed = try borrow(start, end)
        if let path = TraceGeometry.span(from: first, to: last, in: borrowed) {
            return TraceLeg(kind: .borrowed, points: path)
        }
        if let path = TraceGeometry.bridge(from: first, to: last, in: own) {
            return TraceLeg(kind: .bridged, points: path)
        }
        return TraceLeg(kind: .straight, points: [first, last])
    }

    static func run(_ stations: [StationSummary], own: [[Coordinate]], borrow: Borrow) rethrows -> TraceRun {
        let legs = try zip(stations, stations.dropFirst()).map { try leg(from: $0, to: $1, own: own, borrow: borrow) }
        guard let last = legs.last?.points.last else { return TraceRun(legs: [], dots: stations.map(\.coordinate)) }
        return TraceRun(legs: legs, dots: legs.compactMap(\.points.first) + [last])
    }

    static func stationRuns(of profile: LineProfile) -> [[StationSummary]] {
        let stations = profile.stops.map(\.station)
        return LineLayout.groups(of: profile).map { group in
            let junction = stations.first { $0.id == group.id }.map { [$0] } ?? []
            return junction + group.stops.map(\.station)
        }
    }
}

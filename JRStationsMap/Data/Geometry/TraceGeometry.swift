import Foundation

struct TraceHit: Equatable {
    let distance: Double
    let segment: Int
    let fraction: Double

    func isBefore(_ other: TraceHit) -> Bool {
        segment < other.segment || (segment == other.segment && fraction <= other.fraction)
    }
}

struct TraceAnchor {
    let piece: [Coordinate]
    let hit: TraceHit
}

enum TraceGeometry {
    static let near = 400.0
    static let closedGap = 1_000.0
    static let metersPerDegree = 111_320.0

    static func pieces(_ encoded: [String]) -> [[Coordinate]] {
        encoded.map { piece in
            EncodedPolyline.decode(piece).map { Coordinate(latitude: $0.latitude, longitude: $0.longitude) }
        }
        .filter { $0.count > 1 }
    }

    static func segmentHits(_ point: Coordinate, on piece: [Coordinate]) -> [TraceHit] {
        let scale = cos(point.latitude * .pi / 180) * metersPerDegree
        let local = { (other: Coordinate) in
            let east = (other.longitude - point.longitude) * scale
            return (east: east, north: (other.latitude - point.latitude) * metersPerDegree)
        }
        return zip(piece, piece.dropFirst()).enumerated().map { index, pair in
            let start = local(pair.0)
            let end = local(pair.1)
            let deltaEast = end.east - start.east
            let deltaNorth = end.north - start.north
            let squared = deltaEast * deltaEast + deltaNorth * deltaNorth
            let along = -(start.east * deltaEast + start.north * deltaNorth)
            let fraction = squared == 0 ? 0 : min(1, max(0, along / squared))
            let distance = hypot(start.east + fraction * deltaEast, start.north + fraction * deltaNorth)
            return TraceHit(distance: distance, segment: index, fraction: fraction)
        }
    }

    static func project(_ point: Coordinate, on piece: [Coordinate]) -> TraceHit {
        let none = TraceHit(distance: .infinity, segment: 0, fraction: 0)
        return segmentHits(point, on: piece).reduce(none) { $1.distance < $0.distance ? $1 : $0 }
    }

    static func hits(_ point: Coordinate, on piece: [Coordinate]) -> [TraceHit] {
        var runs: [[TraceHit]] = [[]]
        for hit in segmentHits(point, on: piece) {
            if hit.distance <= near {
                runs[runs.count - 1].append(hit)
            } else {
                runs.append([])
            }
        }
        return runs.compactMap { run in run.min { $0.distance < $1.distance } }
    }

    static func point(on piece: [Coordinate], at hit: TraceHit) -> Coordinate {
        let start = piece[hit.segment]
        let end = piece[hit.segment + 1]
        return Coordinate(
            latitude: start.latitude + (end.latitude - start.latitude) * hit.fraction,
            longitude: start.longitude + (end.longitude - start.longitude) * hit.fraction
        )
    }

    static let head = TraceHit(distance: 0, segment: 0, fraction: 0)

    static func tail(of piece: [Coordinate]) -> TraceHit {
        TraceHit(distance: 0, segment: piece.count - 2, fraction: 1)
    }

    static func slice(_ piece: [Coordinate], from start: TraceHit, to end: TraceHit) -> [Coordinate] {
        let middle =
            start.isBefore(end)
            ? Array(piece[(start.segment + 1)..<(end.segment + 1)])
            : Array(piece[(end.segment + 1)..<(start.segment + 1)].reversed())
        return [point(on: piece, at: start)] + middle + [point(on: piece, at: end)]
    }

    static func routes(on piece: [Coordinate], from start: TraceHit, to end: TraceHit) -> [[Coordinate]] {
        let direct = slice(piece, from: start, to: end)
        guard piece[0].meters(to: piece[piece.count - 1]) <= closedGap else { return [direct] }
        let around =
            start.isBefore(end)
            ? slice(piece, from: start, to: head) + slice(piece, from: tail(of: piece), to: end)
            : slice(piece, from: start, to: tail(of: piece)) + slice(piece, from: head, to: end)
        return [direct, around]
    }

    static func length(_ path: [Coordinate]) -> Double {
        zip(path, path.dropFirst()).reduce(0) { $0 + $1.0.meters(to: $1.1) }
    }

    static func span(from start: Coordinate, to end: Coordinate, in pieces: [[Coordinate]]) -> [Coordinate]? {
        let options: [(score: Double, path: [Coordinate])] = pieces.flatMap { piece in
            hits(start, on: piece).flatMap { first in
                hits(end, on: piece).flatMap { last in
                    routes(on: piece, from: first, to: last).map { path in
                        (score: first.distance + last.distance + length(path), path: path)
                    }
                }
            }
        }
        return options.min { $0.score < $1.score }?.path
    }

    static func nearest(_ point: Coordinate, in pieces: [[Coordinate]]) -> TraceAnchor? {
        pieces.map { TraceAnchor(piece: $0, hit: project(point, on: $0)) }
            .filter { $0.hit.distance <= near }
            .min { $0.hit.distance < $1.hit.distance }
    }

    static func tip(of piece: [Coordinate], toward target: Coordinate) -> TraceHit {
        target.meters(to: piece[0]) <= target.meters(to: piece[piece.count - 1]) ? head : tail(of: piece)
    }

    static func join(_ leaving: TraceAnchor, _ arriving: TraceAnchor, toward target: Coordinate) -> [Coordinate] {
        let entry = tip(of: arriving.piece, toward: target)
        let exit = project(point(on: arriving.piece, at: entry), on: leaving.piece)
        return slice(leaving.piece, from: leaving.hit, to: exit) + slice(arriving.piece, from: entry, to: arriving.hit)
    }

    static func bridge(from start: Coordinate, to end: Coordinate, in pieces: [[Coordinate]]) -> [Coordinate]? {
        guard let first = nearest(start, in: pieces), let last = nearest(end, in: pieces) else { return nil }
        let forward = join(first, last, toward: start)
        let backward = Array(join(last, first, toward: end).reversed())
        return [forward, backward].min { length($0) < length($1) }
    }
}

import Foundation

struct StationTrack: Identifiable, Hashable, Sendable {
    let id: String
    let line: RailLine
    let points: [Coordinate]
}

enum StationTracks {
    static let reach: Double = 10_500

    static func near(_ station: Coordinate, line: LineSummary, shape: [[Coordinate]]) -> [StationTrack] {
        shape.flatMap { clipped($0, around: station) }.enumerated().map { index, points in
            StationTrack(id: "\(line.id) \(index)", line: RailLine(line), points: points)
        }
    }

    static func clipped(_ piece: [Coordinate], around station: Coordinate) -> [[Coordinate]] {
        var runs: [[Coordinate]] = []
        var isInside = false
        for (start, end) in zip(piece, piece.dropFirst()) {
            guard passes(start, end, near: station) else {
                isInside = false
                continue
            }
            if isInside {
                runs[runs.count - 1].append(end)
            } else {
                runs.append([start, end])
            }
            isInside = true
        }
        return runs
    }

    static func passes(_ start: Coordinate, _ end: Coordinate, near station: Coordinate) -> Bool {
        let scale = MapScale(origin: station, metersPerPoint: 1)
        let first = scale.offset(of: start)
        let second = scale.offset(of: end)
        return min(first.width, second.width) <= reach && max(first.width, second.width) >= -reach
            && min(first.height, second.height) <= reach && max(first.height, second.height) >= -reach
    }
}

extension StationContent {
    static func tracks(for detail: StationDetail, from store: any StationStore) async throws -> [StationTrack] {
        var found: [StationTrack] = []
        for entry in detail.lines {
            guard let profile = try await store.line(id: entry.id) else { continue }
            let shape = TraceGeometry.pieces(profile.shape)
            found += StationTracks.near(detail.summary.coordinate, line: profile.line, shape: shape)
        }
        return found
    }
}

import CoreGraphics

struct ShinkansenPiece: Equatable {
    let lineID: String
    let points: [CGPoint]
}

enum ShinkansenRoute {
    static let join: CGFloat = 8
    static let step: CGFloat = 1.5
    static let shortest: CGFloat = 24

    static func routes(_ pieces: [ShinkansenPiece], in area: CGRect) -> [[CGPoint]] {
        joined(pieces)
            .flatMap { visible(thinned($0), in: area) }
            .filter { length($0) >= shortest }
    }

    static func joined(_ pieces: [ShinkansenPiece]) -> [[CGPoint]] {
        var found: [ShinkansenPiece] = []
        for piece in pieces where piece.points.count > 1 {
            if let last = found.last, last.lineID == piece.lineID, let end = last.points.last,
                let start = piece.points.first, distance(end, start) <= join
            {
                found[found.count - 1] = ShinkansenPiece(
                    lineID: piece.lineID, points: last.points + piece.points.dropFirst())
            } else {
                found.append(piece)
            }
        }
        return found.map(\.points)
    }

    static func thinned(_ path: [CGPoint]) -> [CGPoint] {
        guard let first = path.first, let last = path.last, path.count > 2 else { return path }
        var kept = [first]
        for point in path.dropFirst().dropLast() where distance(kept[kept.count - 1], point) >= step {
            kept.append(point)
        }
        return kept + [last]
    }

    static func visible(_ path: [CGPoint], in area: CGRect) -> [[CGPoint]] {
        var runs: [[CGPoint]] = []
        var isOpen = false
        for (start, end) in zip(path, path.dropFirst()) {
            guard touches(start, end, area) else {
                isOpen = false
                continue
            }
            if isOpen {
                runs[runs.count - 1].append(end)
            } else {
                runs.append([start, end])
                isOpen = true
            }
        }
        return runs
    }

    static func touches(_ start: CGPoint, _ end: CGPoint, _ area: CGRect) -> Bool {
        meets(start.x, end.x, area.minX, area.maxX) && meets(start.y, end.y, area.minY, area.maxY)
    }

    private static func meets(_ start: CGFloat, _ end: CGFloat, _ low: CGFloat, _ high: CGFloat) -> Bool {
        (start >= low || end >= low) && (start <= high || end <= high)
    }

    static func beside(_ path: [CGPoint], by offsets: [Double]) -> [[CGPoint]] {
        guard path.count > 1 else { return offsets.map { _ in path } }
        let points = path.map { SIMD2(Double($0.x), Double($0.y)) }
        let sides = LaneSpread.sides(points)
        return offsets.map { offset in
            points.indices.map { index in
                let moved = points[index] - sides[index] * offset
                return CGPoint(x: moved.x, y: moved.y)
            }
        }
    }

    static func length(_ path: [CGPoint]) -> CGFloat {
        zip(path, path.dropFirst()).reduce(0) { $0 + distance($1.0, $1.1) }
    }

    static func distance(_ start: CGPoint, _ end: CGPoint) -> CGFloat {
        hypot(end.x - start.x, end.y - start.y)
    }

    static func passes(_ path: [CGPoint], within reach: CGFloat, of point: CGPoint) -> Bool {
        let (left, right) = (point.x - reach, point.x + reach)
        let (top, bottom) = (point.y - reach, point.y + reach)
        for index in path.indices.dropFirst() {
            let (start, end) = (path[index - 1], path[index])
            if meets(start.x, end.x, left, right), meets(start.y, end.y, top, bottom),
                distance(from: point, start: start, end: end) < reach
            {
                return true
            }
        }
        return false
    }

    private static func distance(from point: CGPoint, start: CGPoint, end: CGPoint) -> CGFloat {
        let along = CGVector(dx: end.x - start.x, dy: end.y - start.y)
        let squared = along.dx * along.dx + along.dy * along.dy
        guard squared > 0 else { return distance(point, start) }
        let share = ((point.x - start.x) * along.dx + (point.y - start.y) * along.dy) / squared
        let held = min(1, max(0, share))
        return distance(point, CGPoint(x: start.x + along.dx * held, y: start.y + along.dy * held))
    }
}

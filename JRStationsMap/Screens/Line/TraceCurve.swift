import SwiftUI

enum TraceCurve {
    static func simplified(_ points: [CGPoint], tolerance: CGFloat) -> [CGPoint] {
        guard points.count > 2, let first = points.first, let last = points.last else { return points }
        let offsets = points.dropFirst().dropLast().map { offset(of: $0, from: first, to: last) }
        guard let widest = offsets.max(), widest > tolerance, let index = offsets.firstIndex(of: widest) else {
            return [first, last]
        }
        let head = simplified(Array(points[...(index + 1)]), tolerance: tolerance)
        let tail = simplified(Array(points[(index + 1)...]), tolerance: tolerance)
        return head.dropLast() + tail
    }

    static func offset(of point: CGPoint, from start: CGPoint, to end: CGPoint) -> CGFloat {
        let length = distance(start, end)
        guard length > 0 else { return distance(start, point) }
        let cross = (end.x - start.x) * (start.y - point.y) - (start.x - point.x) * (end.y - start.y)
        return abs(cross) / length
    }

    static func distance(_ first: CGPoint, _ second: CGPoint) -> CGFloat {
        hypot(second.x - first.x, second.y - first.y)
    }

    static func distinct(_ points: [CGPoint], gap: CGFloat) -> [CGPoint] {
        points.reduce(into: []) { kept, point in
            if let last = kept.last, distance(last, point) <= gap { return }
            kept.append(point)
        }
    }

    static func samples(along points: [CGPoint], every step: CGFloat) -> [CGPoint] {
        zip(points, points.dropFirst()).flatMap { start, end in
            let count = max(1, Int(distance(start, end) / step))
            return (0..<count).map { index in
                let fraction = CGFloat(index) / CGFloat(count)
                return CGPoint(
                    x: start.x + (end.x - start.x) * fraction, y: start.y + (end.y - start.y) * fraction
                )
            }
        }
    }

    static func path(through points: [CGPoint]) -> Path {
        guard points.count > 2, let first = points.first, let last = points.last else {
            return Path { $0.addLines(points) }
        }
        let padded = [mirrored(points[1], over: first)] + points + [mirrored(points[points.count - 2], over: last)]
        return Path { path in
            path.move(to: first)
            for index in 1..<(padded.count - 2) {
                let bend = controls(Array(padded[(index - 1)...(index + 2)]))
                path.addCurve(to: padded[index + 1], control1: bend.first, control2: bend.second)
            }
        }
    }

    static func mirrored(_ point: CGPoint, over center: CGPoint) -> CGPoint {
        CGPoint(x: center.x * 2 - point.x, y: center.y * 2 - point.y)
    }

    static func controls(_ points: [CGPoint]) -> (first: CGPoint, second: CGPoint) {
        let steps = zip(points, points.dropFirst()).map { max(distance($0, $1).squareRoot(), 0.001) }
        let along = { (axis: KeyPath<CGPoint, CGFloat>) in
            let values = points.map { $0[keyPath: axis] }
            let chord = values[2] - values[1]
            let entry = (values[1] - values[0]) / steps[0] - (values[2] - values[0]) / (steps[0] + steps[1])
            let exit = (values[3] - values[2]) / steps[2] - (values[3] - values[1]) / (steps[1] + steps[2])
            return (values[1] + (chord + steps[1] * entry) / 3, values[2] - (chord + steps[1] * exit) / 3)
        }
        let horizontal = along(\.x)
        let vertical = along(\.y)
        return (CGPoint(x: horizontal.0, y: vertical.0), CGPoint(x: horizontal.1, y: vertical.1))
    }
}

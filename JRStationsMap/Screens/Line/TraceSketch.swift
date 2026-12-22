import CoreGraphics

struct TraceMark: Hashable {
    let name: LocalizedText
    let point: CGPoint
    let isMain: Bool

    var radius: CGFloat { isMain ? 5 : 4 }

    var ring: CGRect {
        let reach = radius + TraceSketch.ringWidth / 2
        return CGRect(x: point.x - reach, y: point.y - reach, width: reach * 2, height: reach * 2)
    }
}

struct TraceSketch {
    static let lineWidth: CGFloat = 5
    static let ringWidth: CGFloat = 2.5
    static let dotShare: CGFloat = 0.22
    static let dotRadii: ClosedRange<CGFloat> = 1.1...1.7
    static let markGap: CGFloat = 14
    static let stationGap: CGFloat = 9

    let paths: [[CGPoint]]
    let nearby: [[CGPoint]]
    let dots: [CGPoint]
    let dotRadius: CGFloat?
    let marks: [TraceMark]

    init(trace: LineTrace, frame: TraceFrame) {
        paths = trace.runs.map { run in
            let legs = run.legs + [run.closing].compactMap { $0 }
            let points = legs.flatMap { TraceCurve.simplified($0.points.map(frame.point), tolerance: 0.5) }
            return TraceCurve.distinct(points, gap: 0.2)
        }
        .filter { $0.count > 1 }
        nearby = trace.nearby.map { TraceCurve.simplified($0.map(frame.point), tolerance: 0.4) }
        dots = trace.stations.map(frame.point)
        dotRadius = Self.radius(in: trace, frame: frame)
        marks = Self.marks(of: trace, frame: frame)
    }

    static func radius(in trace: LineTrace, frame: TraceFrame) -> CGFloat? {
        let gaps = trace.runs.flatMap { run in
            let points = run.dots.map(frame.point)
            return zip(points, points.dropFirst()).map(TraceCurve.distance)
        }
        .sorted()
        guard !gaps.isEmpty else { return nil }
        let radius = min(gaps[gaps.count / 4] * dotShare, dotRadii.upperBound)
        return radius < dotRadii.lowerBound ? nil : radius
    }

    static func marks(of trace: LineTrace, frame: TraceFrame) -> [TraceMark] {
        let mainStations = trace.runs.first?.dots.map(frame.point) ?? []
        return trace.ends.reduce(into: []) { marks, end in
            let point = frame.point(end.point)
            let isClear = { (others: [CGPoint], gap: CGFloat) in
                others.allSatisfy { TraceCurve.distance($0, point) >= gap }
            }
            if end.isMain || (isClear(marks.map(\.point), markGap) && isClear(mainStations, stationGap)) {
                marks.append(TraceMark(name: end.station.name, point: point, isMain: end.isMain))
            }
        }
    }
}

import MapKit

struct LaneMark: Equatable {
    let start: Int
    let lane: Double

    static func parse(_ text: String?) -> [LaneMark] {
        (text ?? "").split(separator: " ").compactMap { mark in
            let parts = mark.split(separator: ":")
            guard parts.count == 2, let start = Int(parts[0]), let lane = Double(parts[1]) else { return nil }
            return LaneMark(start: start, lane: lane)
        }
    }
}

struct LaneSpread: Equatable {
    struct Stop: Equatable {
        let distance: Double
        let lane: Double
    }

    static let reach = 10.0
    static let tightest = 0.5
    static let shortest = 0.5
    static let slack = 0.2
    static let steps = 4.0

    let spacing: Double

    init(spacing: Double) {
        self.spacing = spacing
    }

    init(scale: Double, latitude: Double) {
        spacing = exp2(
            (log2(Self.exactSpacing(scale: scale, latitude: latitude)) * Self.steps).rounded() / Self.steps)
    }

    static func exactSpacing(scale: Double, latitude: Double) -> Double {
        360 * TraceGeometry.metersPerDegree * cos(latitude * .pi / 180) / scale
            * LineWeight(scale: scale, latitude: latitude).lane
    }

    func following(scale: Double, latitude: Double) -> LaneSpread {
        guard scale > 0, scale.isFinite else { return self }
        let drift = abs(log2(Self.exactSpacing(scale: scale, latitude: latitude) / spacing))
        return drift < Self.slack ? self : LaneSpread(scale: scale, latitude: latitude)
    }

    func apply(_ track: [CLLocationCoordinate2D], lanes: [LaneMark]) -> [CLLocationCoordinate2D] {
        guard track.count > 1, let first = track.first, !lanes.isEmpty else { return track }
        let degree = TraceGeometry.metersPerDegree
        let scale = SIMD2(degree * cos(first.latitude * .pi / 180), degree)
        let points = track.map { SIMD2($0.longitude, $0.latitude) * scale }
        let along = Self.distances(points)
        let marks = stops(lanes, along: along)
        let cuts = Self.cuts(along + marks.map(\.distance), upTo: along[along.count - 1])
        let middle = Self.blend(cuts, along: along) { points[$0] + (points[$0 + 1] - points[$0]) * $1 }
        let shifts = Self.blend(cuts, along: marks.map(\.distance)) { index, share in
            marks[index].lane + (marks[index + 1].lane - marks[index].lane) * share
        }
        return zip(zip(middle, Self.sides(middle)), shifts).map { place, shift in
            let moved = (place.0 + place.1 * shift * spacing) / scale
            return CLLocationCoordinate2D(latitude: moved.y, longitude: moved.x)
        }
    }

    func stops(_ lanes: [LaneMark], along: [Double]) -> [Stop] {
        let total = along[along.count - 1]
        let starts = lanes.map { along[min($0.start, along.count - 1)] } + [total]
        let changes = lanes.indices.dropFirst().flatMap { index in
            [
                Stop(
                    distance: max(starts[index] - spacing * Self.reach, (starts[index - 1] + starts[index]) / 2),
                    lane: lanes[index - 1].lane
                ),
                Stop(
                    distance: min(starts[index] + spacing * Self.reach, (starts[index] + starts[index + 1]) / 2),
                    lane: lanes[index].lane
                ),
            ]
        }
        return [Stop(distance: 0, lane: lanes[0].lane)] + changes
            + [Stop(distance: total, lane: lanes[lanes.count - 1].lane)]
    }

    static func distances(_ points: [SIMD2<Double>]) -> [Double] {
        var walked = 0.0
        return [0]
            + zip(points, points.dropFirst()).map { start, end in
                walked += length(end - start)
                return walked
            }
    }

    static func cuts(_ distances: [Double], upTo total: Double) -> [Double] {
        let inner = distances.filter { $0 > shortest && $0 < total - shortest }.sorted()
        return inner.reduce(into: [0.0]) { kept, distance in
            if distance - kept[kept.count - 1] > shortest { kept.append(distance) }
        } + [total]
    }

    static func blend<Value>(_ cuts: [Double], along: [Double], mix: (Int, Double) -> Value) -> [Value] {
        var index = 0
        return cuts.map { cut in
            while index < along.count - 2, along[index + 1] < cut { index += 1 }
            let length = along[index + 1] - along[index]
            return mix(index, length > 0 ? min(1, max(0, (cut - along[index]) / length)) : 0)
        }
    }

    static func sides(_ points: [SIMD2<Double>]) -> [SIMD2<Double>] {
        let headings = zip(points, points.dropFirst()).map { unit($1 - $0) }
        return points.indices.map { index in
            let before = headings[max(0, index - 1)]
            let after = headings[min(headings.count - 1, index)]
            let middle = unit(before + after)
            return SIMD2(middle.y, -middle.x) / max(tightest, (middle * before).sum())
        }
    }

    static func unit(_ offset: SIMD2<Double>) -> SIMD2<Double> {
        let size = length(offset)
        return size > 0 ? offset / size : offset
    }

    static func length(_ offset: SIMD2<Double>) -> Double {
        (offset * offset).sum().squareRoot()
    }
}

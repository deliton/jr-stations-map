import MapKit

struct ExpressPath: Identifiable {
    let id: String
    let lineID: String
    let coordinates: [CLLocationCoordinate2D]

    static func unshared(_ lines: [LinePath]) -> [ExpressPath] {
        var drawn: Set<SIMD4<Double>> = []
        return lines.filter { $0.kind == .shinkansen }.flatMap { line in
            fresh(line.coordinates, drawn: &drawn).enumerated().map { index, stretch in
                ExpressPath(id: "\(line.id) \(index)", lineID: line.lineID, coordinates: stretch)
            }
        }
    }

    private static func fresh(
        _ track: [CLLocationCoordinate2D], drawn: inout Set<SIMD4<Double>>
    ) -> [[CLLocationCoordinate2D]] {
        var stretches: [[CLLocationCoordinate2D]] = []
        var isOpen = false
        for (start, end) in zip(track, track.dropFirst()) {
            guard drawn.insert(leg(start, end)).inserted else {
                isOpen = false
                continue
            }
            if isOpen {
                stretches[stretches.count - 1].append(end)
            } else {
                stretches.append([start, end])
                isOpen = true
            }
        }
        return stretches
    }

    static func leg(_ start: CLLocationCoordinate2D, _ end: CLLocationCoordinate2D) -> SIMD4<Double> {
        let first = SIMD2(start.longitude, start.latitude)
        let last = SIMD2(end.longitude, end.latitude)
        let isEastward = first.x == last.x ? first.y <= last.y : first.x < last.x
        return isEastward ? SIMD4(lowHalf: first, highHalf: last) : SIMD4(lowHalf: last, highHalf: first)
    }
}

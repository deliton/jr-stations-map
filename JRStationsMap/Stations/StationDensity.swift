import MapKit

enum StationDensity {
    static let spacing: Double = 30
    static let step = 2.0.squareRoot()

    static func scale(of region: MKCoordinateRegion, width: Double) -> Double {
        width * 360 / region.span.longitudeDelta
    }

    static func scale(from start: Coordinate, to end: Coordinate, apart points: Double) -> Double? {
        let length = distance(start, end)
        return length > 0 ? points / length : nil
    }

    static func distance(_ start: Coordinate, _ end: Coordinate) -> Double {
        let offset = position(end) - position(start)
        return (offset.x * offset.x + offset.y * offset.y).squareRoot()
    }

    static func position(_ place: Coordinate) -> SIMD2<Double> {
        let latitude = place.latitude * .pi / 180
        return SIMD2(place.longitude / 360 + 0.5, 0.5 - asinh(tan(latitude)) / (2 * .pi))
    }

    static func clearances(_ ranked: [Coordinate]) -> [Double] {
        let points = ranked.map(position)
        var squares: [Double] = []
        squares.reserveCapacity(points.count)
        for (index, point) in points.enumerated() {
            var nearest = Double.infinity
            for other in 0..<index {
                let offset = point - points[other]
                let square = offset.x * offset.x + offset.y * offset.y
                if square < nearest, square < squares[other] {
                    nearest = square
                }
            }
            squares.append(nearest)
        }
        return squares.map { $0.squareRoot() }
    }
}

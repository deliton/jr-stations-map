import MapKit

enum StationDensity {
    static let spacing: Double = 30
    static let tagSpacing: Double = 90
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

    static func turned(_ way: SIMD2<Double>, by heading: Double) -> SIMD2<Double> {
        let turn = heading * .pi / 180
        return SIMD2(way.x * cos(turn) + way.y * sin(turn), way.y * cos(turn) - way.x * sin(turn))
    }

    static func clearances(_ ranked: [Coordinate]) -> [Double] {
        let points = ranked.map(position)
        var squares: [Double] = []
        var westToEast: [Int] = []
        for (index, point) in points.enumerated() {
            let place = slot(for: point.x, in: westToEast, points)
            let east = nearest(to: point, westToEast[place...], points, squares, limit: .infinity)
            squares.append(nearest(to: point, westToEast[..<place].reversed(), points, squares, limit: east))
            westToEast.insert(index, at: place)
        }
        return squares.map { $0.squareRoot() }
    }

    private static func slot(for longitude: Double, in order: [Int], _ points: [SIMD2<Double>]) -> Int {
        var low = 0
        var high = order.count
        while low < high {
            let middle = (low + high) / 2
            if points[order[middle]].x < longitude {
                low = middle + 1
            } else {
                high = middle
            }
        }
        return low
    }

    private static func nearest(
        to point: SIMD2<Double>, _ others: some Sequence<Int>, _ points: [SIMD2<Double>], _ squares: [Double],
        limit: Double
    ) -> Double {
        var nearest = limit
        for other in others {
            let offset = points[other] - point
            guard offset.x * offset.x < nearest else { break }
            let square = offset.x * offset.x + offset.y * offset.y
            if square < nearest, square < squares[other] {
                nearest = square
            }
        }
        return nearest
    }
}

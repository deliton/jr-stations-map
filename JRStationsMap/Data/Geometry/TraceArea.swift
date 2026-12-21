import CoreGraphics
import Foundation

struct TraceArea: Hashable {
    let south: Double
    let north: Double
    let west: Double
    let east: Double

    init(south: Double, north: Double, west: Double, east: Double) {
        self.south = south
        self.north = north
        self.west = west
        self.east = east
    }

    init?(_ points: [Coordinate]) {
        guard let first = points.first else { return nil }
        self.init(
            south: points.map(\.latitude).reduce(first.latitude, min),
            north: points.map(\.latitude).reduce(first.latitude, max),
            west: points.map(\.longitude).reduce(first.longitude, min),
            east: points.map(\.longitude).reduce(first.longitude, max)
        )
    }

    var center: Coordinate {
        Coordinate(latitude: (south + north) / 2, longitude: (west + east) / 2)
    }

    var widthScale: Double { cos(center.latitude * .pi / 180) }

    var spanX: Double { max((east - west) * widthScale, 1e-6) }

    var spanY: Double { max(north - south, 1e-6) }

    func grown(by share: Double) -> TraceArea {
        let latitude = (north - south) * share
        let longitude = (east - west) * share
        return TraceArea(
            south: south - latitude, north: north + latitude, west: west - longitude, east: east + longitude
        )
    }

    func meets(_ other: TraceArea) -> Bool {
        south <= other.north && north >= other.south && west <= other.east && east >= other.west
    }
}

struct TraceFrame: Hashable {
    static let inset = CGSize(width: 30, height: 26)
    static let heights: ClosedRange<CGFloat> = 170...280

    let area: TraceArea
    let size: CGSize

    init(area: TraceArea, width: CGFloat) {
        let drawn = max(Double(width - Self.inset.width * 2), 1)
        let fitted = CGFloat(drawn * area.spanY / area.spanX) + Self.inset.height * 2
        self.area = area
        size = CGSize(width: width, height: min(max(fitted, Self.heights.lowerBound), Self.heights.upperBound))
    }

    var scale: Double {
        let width = max(Double(size.width - Self.inset.width * 2), 1)
        return min(width / area.spanX, Double(size.height - Self.inset.height * 2) / area.spanY)
    }

    var visible: TraceArea {
        let latitude = Double(size.height) / 2 / scale
        let longitude = Double(size.width) / 2 / scale / area.widthScale
        let center = area.center
        return TraceArea(
            south: center.latitude - latitude, north: center.latitude + latitude,
            west: center.longitude - longitude, east: center.longitude + longitude
        )
    }

    func point(_ coordinate: Coordinate) -> CGPoint {
        let center = area.center
        return CGPoint(
            x: Double(size.width) / 2 + (coordinate.longitude - center.longitude) * area.widthScale * scale,
            y: Double(size.height) / 2 - (coordinate.latitude - center.latitude) * scale
        )
    }
}

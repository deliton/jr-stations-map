import MapKit
import SwiftUI

enum EncodedPolyline {
    static func decode(_ text: String) -> [CLLocationCoordinate2D] {
        var bytes = Array(text.utf8)[...]
        var latitude = 0
        var longitude = 0
        var coordinates: [CLLocationCoordinate2D] = []
        while let deltaLatitude = number(&bytes), let deltaLongitude = number(&bytes) {
            latitude += deltaLatitude
            longitude += deltaLongitude
            coordinates.append(
                CLLocationCoordinate2D(latitude: Double(latitude) / 1e5, longitude: Double(longitude) / 1e5)
            )
        }
        return coordinates
    }

    static func number(_ bytes: inout ArraySlice<UInt8>) -> Int? {
        var result = 0
        var shift = 0
        while let byte = bytes.popFirst() {
            let chunk = Int(byte) - 63
            result |= (chunk & 0x1F) << shift
            shift += 5
            if chunk < 0x20 {
                return result & 1 == 1 ? ~(result >> 1) : result >> 1
            }
        }
        return nil
    }
}

enum LineColor {
    static let fallback = Color(red: 0.45, green: 0.47, blue: 0.5)

    static func color(_ hex: String?) -> Color {
        guard let hex, hex.count == 6, let value = Int(hex, radix: 16) else { return fallback }
        return Color(
            red: Double((value >> 16) & 0xFF) / 255,
            green: Double((value >> 8) & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255
        )
    }
}

struct LinePath: Identifiable {
    let id: String
    let lineID: String
    let color: Color
    let coordinates: [CLLocationCoordinate2D]
    let south: Double
    let north: Double
    let west: Double
    let east: Double

    init(id: String, lineID: String, color: Color, coordinates: [CLLocationCoordinate2D]) {
        self.id = id
        self.lineID = lineID
        self.color = color
        self.coordinates = coordinates
        south = coordinates.map(\.latitude).min() ?? 0
        north = coordinates.map(\.latitude).max() ?? 0
        west = coordinates.map(\.longitude).min() ?? 0
        east = coordinates.map(\.longitude).max() ?? 0
    }

    func meets(_ area: StationArea) -> Bool {
        south <= area.north && north >= area.south && west <= area.east && east >= area.west
    }
}

enum LineDetail {
    case overview
    case close

    static let switchSpan = 1.0

    var zoom: Double {
        switch self {
        case .overview: 0
        case .close: 10
        }
    }

    static func fitting(_ region: MKCoordinateRegion) -> LineDetail {
        region.span.latitudeDelta > switchSpan ? .overview : .close
    }
}

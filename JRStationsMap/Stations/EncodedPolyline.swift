import MapKit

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
        var chunk = 0x20
        while chunk >= 0x20, let byte = bytes.popFirst() {
            chunk = Int(byte) - 63
            result |= (chunk & 0x1F) << shift
            shift += 5
        }
        guard chunk < 0x20 else { return nil }
        return result & 1 == 1 ? ~(result >> 1) : result >> 1
    }
}

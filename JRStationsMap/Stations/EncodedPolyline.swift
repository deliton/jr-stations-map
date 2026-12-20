import MapKit

enum EncodedPolyline {
    static func decode(_ text: String) -> [CLLocationCoordinate2D] {
        var bytes = ArraySlice(text.utf8)
        var deltas: [Int] = []
        while let delta = number(&bytes) {
            deltas.append(delta)
        }
        var latitude = 0
        var longitude = 0
        return stride(from: 1, to: deltas.count, by: 2).map { index in
            latitude += deltas[index - 1]
            longitude += deltas[index]
            return CLLocationCoordinate2D(latitude: Double(latitude) / 1e5, longitude: Double(longitude) / 1e5)
        }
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

import CoreGraphics

enum MapTapTarget: Hashable {
    case station(String)
    case place(String)
}

struct MapTapSpot {
    let id: String
    let point: CGPoint

    func distance(to tap: CGPoint) -> CGFloat {
        hypot(point.x - tap.x, point.y - tap.y)
    }
}

struct MapTapTargets {
    static let reach: CGFloat = Size.hit / 2

    let stations: [MapTapSpot]
    let pins: [MapTapSpot]

    func target(at tap: CGPoint) -> MapTapTarget? {
        let pin = pins.first { MapPinLayout.box(at: $0.point).contains(tap) }
        let station = stations.min { $0.distance(to: tap) < $1.distance(to: tap) }
        guard let station, station.distance(to: tap) <= Self.reach else {
            return pin.map { .place($0.id) }
        }
        guard let pin, Self.isCloser(pin, than: station, to: tap) else { return .station(station.id) }
        return .place(pin.id)
    }

    private static func isCloser(_ pin: MapTapSpot, than station: MapTapSpot, to tap: CGPoint) -> Bool {
        let away = station.distance(to: tap)
        let head = CGPoint(x: pin.point.x, y: pin.point.y - MapPinLayout.pinBox.height / 2)
        return away > MapPinLayout.dotReach && hypot(head.x - tap.x, head.y - tap.y) < away
    }
}

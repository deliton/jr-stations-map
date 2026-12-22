import CoreGraphics

struct MapPinLayout {
    static let pinBox = CGSize(width: Size.hit, height: 46)
    static let dotReach: CGFloat = Size.stationDot / 2 + 2
    static let hubReach: CGFloat = Size.hub / 2 + 3
    static let nameSize = CGSize(width: 90, height: 12)
    static let limit = 24

    let stations: [CGPoint]
    var hub: CGPoint?
    var tags: [CGRect] = []

    static func box(at tip: CGPoint) -> CGRect {
        CGRect(
            x: tip.x - pinBox.width / 2, y: tip.y - pinBox.height, width: pinBox.width, height: pinBox.height
        )
    }

    static func taken(by station: CGPoint) -> [CGRect] {
        [
            CGRect(origin: station, size: .zero).insetBy(dx: -dotReach, dy: -dotReach),
            name(under: station, top: Size.hit / 2),
        ]
    }

    static func taken(byHub station: CGPoint) -> [CGRect] {
        [
            CGRect(
                x: station.x - hubReach, y: station.y - StationHub.top, width: 2 * hubReach, height: StationHub.top
            ),
            StationHub.labelBox(above: false).offsetBy(dx: station.x, dy: station.y),
            StationHub.labelBox(above: true).offsetBy(dx: station.x, dy: station.y),
        ]
    }

    private static func name(under station: CGPoint, top: CGFloat) -> CGRect {
        CGRect(origin: CGPoint(x: station.x - nameSize.width / 2, y: station.y + top), size: nameSize)
    }

    static func alternating<Item>(_ first: [Item], _ second: [Item]) -> [Item] {
        let shared = min(first.count, second.count)
        let pairs = zip(first, second).flatMap { [$0, $1] }
        return pairs + first.dropFirst(shared) + second.dropFirst(shared)
    }

    func fitting(_ places: [MapPlaceRecord], project: (Coordinate) -> CGPoint?) -> [MapPlaceRecord] {
        var taken = stations.flatMap(Self.taken(by:)) + (hub.map(Self.taken(byHub:)) ?? []) + tags
        var chosen: [MapPlaceRecord] = []
        for place in places where chosen.count < Self.limit {
            guard let tip = project(place.coordinate) else { continue }
            let box = Self.box(at: tip)
            if !taken.contains(where: box.intersects) {
                taken.append(box)
                chosen.append(place)
            }
        }
        return chosen
    }
}

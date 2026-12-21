import CoreGraphics

struct MapPinLayout {
    static let pinBox = CGSize(width: Size.hit, height: 46)
    static let dotReach: CGFloat = Size.stationDot / 2 + 2
    static let nameBox = CGRect(x: -28, y: Size.hit / 2, width: 56, height: 12)
    static let limit = 24

    let stations: [CGPoint]

    static func box(at tip: CGPoint) -> CGRect {
        CGRect(
            x: tip.x - pinBox.width / 2, y: tip.y - pinBox.height, width: pinBox.width, height: pinBox.height
        )
    }

    static func taken(by station: CGPoint) -> [CGRect] {
        let dot = CGRect(origin: station, size: .zero).insetBy(dx: -dotReach, dy: -dotReach)
        return [dot, nameBox.offsetBy(dx: station.x, dy: station.y)]
    }

    static func alternating<Item>(_ first: [Item], _ second: [Item]) -> [Item] {
        let shared = min(first.count, second.count)
        let pairs = zip(first, second).flatMap { [$0, $1] }
        return pairs + first.dropFirst(shared) + second.dropFirst(shared)
    }

    func fitting(_ places: [MapPlaceRecord], project: (Coordinate) -> CGPoint?) -> [MapPlaceRecord] {
        var taken = stations.flatMap(Self.taken)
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

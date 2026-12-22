import Foundation

enum TagSide: CaseIterable {
    case right
    case left
}

struct TagLayout {
    let scale: Double
    var heading = 0.0
    let hubID: String?
    let dot: CGFloat
    let places: [Coordinate]

    static func box(isHub: Bool, dot: CGFloat, on side: TagSide) -> CGRect {
        guard isHub else { return ShinkansenTag.box(radius: dot / 2, on: side) }
        return ShinkansenTag.box(radius: Size.hub / 2, on: side).offsetBy(dx: 0, dy: -StationHub.lift)
    }

    func sides(of stops: [StationRecord]) -> [String: TagSide] {
        var taken = places.map { MapMarks.pinHead.offsetBy(spot($0)) }
        var sides: [String: TagSide] = [:]
        for stop in stops {
            let middle = spot(stop.place)
            let choices = TagSide.allCases.map { side in
                (side: side, box: Self.box(isHub: stop.id == hubID, dot: dot, on: side).offsetBy(middle))
            }
            if let free = choices.first(where: { !taken.contains(where: $0.box.intersects) }) {
                taken.append(free.box)
                sides[stop.id] = free.side
            }
        }
        return sides
    }

    func spot(_ place: Coordinate) -> CGPoint {
        let north = StationDensity.position(place) * scale
        let turn = heading * .pi / 180
        return CGPoint(x: north.x * cos(turn) + north.y * sin(turn), y: north.y * cos(turn) - north.x * sin(turn))
    }
}

extension CGRect {
    func offsetBy(_ point: CGPoint) -> CGRect {
        offsetBy(dx: point.x, dy: point.y)
    }
}

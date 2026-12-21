import Foundation

enum StretchRole: Hashable, Sendable {
    case previous
    case current
    case next
}

struct StretchSlot: Hashable, Sendable {
    let role: StretchRole
    let stop: LineStop?
    let hasLineBefore: Bool
    let hasLineAfter: Bool
    let isHere: Bool
}

struct LineStretch: Hashable, Sendable {
    let stops: [LineStop]
    let here: Int
    private(set) var focus: Int

    init?(stops: [LineStop], stationID: String) {
        guard let here = stops.firstIndex(where: { $0.station.id == stationID }) else { return nil }
        self.stops = stops
        self.here = here
        focus = here
    }

    var last: Int { stops.count - 1 }
    var atStart: Bool { focus <= 0 }
    var atEnd: Bool { focus >= last }
    var position: Int { focus + 1 }
    var isAtHere: Bool { focus == here }

    var slots: [StretchSlot] {
        [(focus - 1, StretchRole.previous), (focus, .current), (focus + 1, .next)].map { index, role in
            slot(at: index, role: role)
        }
    }

    mutating func stepBack() {
        focus = max(0, focus - 1)
    }

    mutating func stepForward() {
        focus = min(last, focus + 1)
    }

    mutating func returnHere() {
        focus = here
    }

    private func slot(at index: Int, role: StretchRole) -> StretchSlot {
        guard stops.indices.contains(index) else {
            return StretchSlot(role: role, stop: nil, hasLineBefore: false, hasLineAfter: false, isHere: false)
        }
        return StretchSlot(
            role: role,
            stop: stops[index],
            hasLineBefore: index > 0,
            hasLineAfter: index < last,
            isHere: index == here
        )
    }
}

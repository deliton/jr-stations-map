import Foundation

enum StretchRole: Hashable, Sendable {
    case previous
    case current
    case next
}

struct StretchCell: Hashable, Sendable {
    let index: Int
    let role: StretchRole
    let stop: LineStop?
    let hasLineBefore: Bool
    let hasLineAfter: Bool
    let isVisible: Bool

    var isSelected: Bool { role == .current }
}

struct LineStretch: Hashable, Sendable {
    static let reach = 4

    let stops: [LineStop]
    let isLoop: Bool
    private(set) var here: Int
    private(set) var focus: Int
    private(set) var center: Int
    private(set) var isMoving = false
    private(set) var isLeaving = false
    private(set) var moves = 0

    init?(stops: [LineStop], stationID: String, isLoop: Bool = false) {
        let path = StretchPath.stops(through: stationID, in: stops)
        guard let here = path.firstIndex(where: { $0.station.id == stationID }) else { return nil }
        self.stops = path
        self.isLoop = isLoop && path.count > 2
        self.here = here
        focus = here
        center = here
    }

    var highlighted: Int { isMoving ? center : focus }
    var position: Int { wrapped(highlighted) + 1 }
    var atStart: Bool { !contains(focus - 1) }
    var atEnd: Bool { !contains(focus + 1) }
    var isCentered: Bool { center == focus }

    var isOnBranch: Bool { stops.last?.branch != nil && stops.first?.branch == nil }

    var window: [Int] {
        (center - Self.reach...center + Self.reach).filter { isLoop || (-1...stops.count).contains($0) }
    }

    func contains(_ index: Int) -> Bool {
        isLoop || stops.indices.contains(index)
    }

    func stop(at index: Int) -> LineStop? {
        contains(index) ? stops[wrapped(index)] : nil
    }

    func isHere(_ index: Int) -> Bool {
        contains(index) && wrapped(index) == here
    }

    func cell(at index: Int) -> StretchCell {
        StretchCell(
            index: index,
            role: index == highlighted ? .current : (index < highlighted ? .previous : .next),
            stop: stop(at: index),
            hasLineBefore: contains(index) && contains(index - 1),
            hasLineAfter: contains(index) && contains(index + 1),
            isVisible: abs(index - center) <= 1
        )
    }

    func canMove(to index: Int) -> Bool {
        !isLeaving && index != focus && contains(index)
    }

    func canOpen(_ index: Int) -> Bool {
        canMove(to: index) && index != highlighted
    }

    mutating func depart(to index: Int, leaving: Bool = false) {
        guard canMove(to: index) else { return }
        center = index > focus ? index - 1 : index + 1
        focus = index
        isMoving = true
        isLeaving = leaving
        moves += 1
    }

    mutating func arrive() {
        isMoving = false
    }

    mutating func settle() {
        isMoving = false
        center = focus
    }

    mutating func returnHere() {
        focus = here
        isLeaving = false
        settle()
    }

    func landed() -> LineStretch {
        var landed = self
        landed.here = wrapped(focus)
        landed.isMoving = false
        landed.isLeaving = false
        return landed
    }

    private func wrapped(_ index: Int) -> Int {
        let remainder = index % stops.count
        return remainder < 0 ? remainder + stops.count : remainder
    }
}

enum StretchPath {
    static func stops(through stationID: String, in stops: [LineStop]) -> [LineStop] {
        let main = stops.filter { $0.branch == nil }
        guard let branch = stops.first(where: { $0.station.id == stationID })?.branch else { return main }
        let own = stops.filter { $0.branch == branch }
        guard let junction = main.firstIndex(where: { $0.station.id == branch }) else { return own }
        return Array(main[...junction]) + own
    }
}

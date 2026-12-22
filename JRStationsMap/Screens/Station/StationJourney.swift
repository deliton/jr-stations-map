import Foundation
import Observation

struct StationArrival: Hashable, Sendable {
    let lineID: String
    let top: CGFloat
    let openLines: Set<String>
}

struct StationDeparture: Hashable, Sendable {
    let stop: LineStop
    let line: StationLineItem
    let place: Int
    let openLines: Set<String>
}

struct JourneyPage: Identifiable {
    let id: Int
    let content: StationContent
    let arrival: StationArrival?
    let pin: StationPin
}

@MainActor
@Observable
final class StationJourney {
    typealias Load = @Sendable (String) async -> StationContent?

    private(set) var pages: [JourneyPage]
    @ObservationIgnored private var loads: [String: Task<StationContent?, Never>] = [:]
    private let load: Load

    init(content: StationContent, load: @escaping Load) {
        pages = [JourneyPage(id: 0, content: content, arrival: nil, pin: StationPin())]
        self.load = load
    }

    convenience init(content: StationContent, store: (any StationStore)?) {
        self.init(content: content) { id in try? await StationContent.load(id: id, from: store) }
    }

    var isChangingPage: Bool { pages.count > 1 }

    func isFront(_ page: JourneyPage) -> Bool {
        page.id == pages.first?.id
    }

    func prepare(_ stop: LineStop) {
        let id = stop.station.id
        guard loads[id] == nil else { return }
        loads[id] = Task { [load] in await load(id) }
    }

    func content(for stop: LineStop) async -> StationContent? {
        prepare(stop)
        let content = await loads[stop.station.id]?.value
        loads[stop.station.id] = nil
        return content
    }

    func enter(_ content: StationContent, by departure: StationDeparture, top: CGFloat) {
        guard let last = pages.last else { return }
        let arrival = StationArrival(
            lineID: departure.line.id, top: top, openLines: departure.openLines.union([departure.line.id])
        )
        pages.append(
            JourneyPage(
                id: last.id + 1, content: content.arriving(by: departure), arrival: arrival, pin: StationPin()
            )
        )
    }

    func show(_ page: JourneyPage) {
        pages.removeAll { $0.id < page.id }
    }
}

extension StationContent {
    var ownLineCount: Int {
        let own = Set(detail.lines.map(\.id))
        return lines.count { own.contains($0.id) }
    }

    func arriving(by departure: StationDeparture) -> StationContent {
        var line = departure.line
        line.stretch = line.stretch.landed()
        var lines = lines
        if let place = lines.firstIndex(where: { $0.id == line.id }) {
            lines[place] = line
        } else {
            lines.insert(line, at: min(departure.place, lines.count))
        }
        return StationContent(detail: detail, lines: lines, fact: fact, history: history, places: places)
    }
}

@MainActor
struct StationWalk {
    let journey: StationJourney
    let page: JourneyPage

    var openLines: Set<String> { page.arrival?.openLines ?? [] }

    static func alone(_ content: StationContent) -> StationWalk {
        StationWalk(
            journey: StationJourney(content: content, store: nil),
            page: JourneyPage(id: 0, content: content, arrival: nil, pin: StationPin())
        )
    }

    func leave(by departure: StationDeparture) async -> Bool {
        guard let content = await journey.content(for: departure.stop), let top = page.pin.tops[departure.line.id]
        else { return false }
        journey.enter(content, by: departure, top: top)
        return true
    }

    func leaving(orOpen open: @escaping @MainActor (LineStop) -> Void) -> @MainActor (StationDeparture) async -> Bool {
        { departure in
            let left = await leave(by: departure)
            if !left {
                open(departure.stop)
            }
            return left
        }
    }
}

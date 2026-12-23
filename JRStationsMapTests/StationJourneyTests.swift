import SwiftUI
import Testing

@testable import JRStationsMap

@MainActor
@Suite(.serialized)
struct StationJourneyTests {
    static let kyoto = "Q801046"
    static let kyotoLine = "Q1195820-jr-west"
    static let yamanote = "Q693036-jr-east"

    static func content(_ id: String, from store: any StationStore) async throws -> StationContent {
        try #require(try await StationContent.load(id: id, from: store))
    }

    static func until(_ condition: () -> Bool) async throws {
        for _ in 0..<150 where !condition() {
            try await Task.sleep(for: .milliseconds(20))
        }
        #expect(condition())
    }

    static func view(_ stretch: Box<LineStretch>, left: Box<[String]>, isLoaded: Bool = true) -> LineStretchView {
        LineStretchView(
            lineID: "line", color: .blue, stretch: stretch.binding, onDepart: { left.value.append($0.station.id) },
            onLeave: { _ in isLoaded }
        )
    }

    static func departure(
        _ content: StationContent, line id: String, steps: Int, openLines: Set<String> = []
    ) throws -> StationDeparture {
        let place = try #require(content.lines.firstIndex { $0.id == id })
        var line = content.lines[place]
        line.stretch.depart(to: line.stretch.focus + steps, leaving: true)
        line.stretch.arrive()
        let stop = try #require(line.stretch.stop(at: line.stretch.focus))
        return StationDeparture(stop: stop, line: line, place: place, openLines: openLines)
    }

    @Test func arrowsMoveTheDotWithoutLeavingTheStation() async throws {
        let stretch = Box(try #require(StationSample.lines.first).stretch)
        let left = Box<[String]>([])
        let view = Self.view(stretch, left: left)
        view.forward()
        #expect(stretch.value.focus == 2)
        try await Self.until { stretch.value.isCentered && !stretch.value.isMoving }
        view.open(2)
        #expect(stretch.value.focus == 2)
        view.open(1)
        try await Self.until { stretch.value.isCentered && !stretch.value.isMoving }
        #expect(stretch.value.focus == 1)
        view.back()
        view.back()
        try await Self.until { stretch.value.isCentered && !stretch.value.isMoving }
        #expect(stretch.value.focus == 0)
        #expect(stretch.value.here == 1)
        #expect(left.value.isEmpty)
    }

    @Test func anEmptyDotLeavesAndComesBackWhenTheStationDoesNotLoad() async throws {
        let stretch = Box(try #require(StationSample.lines.first).stretch)
        let left = Box<[String]>([])
        Self.view(stretch, left: left).open(2)
        #expect(stretch.value.isLeaving)
        #expect(left.value == ["Q1071821"])
        try await Self.until { !stretch.value.isMoving }
        #expect(stretch.value.position == 3)
        stretch.value.returnHere()
        Self.view(stretch, left: left, isLoaded: false).open(2)
        try await Self.until { !stretch.value.isLeaving }
        #expect(stretch.value.focus == 1)
    }

    @Test func withoutAnimationTheDotIsThereAtOnce() throws {
        let stretch = Box(try #require(StationSample.lines.first).stretch)
        let arrived = Box(false)
        let view = Self.view(stretch, left: Box([]))
        view.move(to: 2, leaving: false, isAnimated: false) { arrived.value = true }
        #expect(arrived.value)
        #expect(stretch.value.isCentered)
        #expect(stretch.value.position == 3)
        view.move(to: 2, leaving: false, isAnimated: false) { arrived.value = false }
        #expect(arrived.value)
    }

    @Test(arguments: zip([180, 420, 700, 420] as [CGFloat], [false, false, false, true]))
    func theNextStationShowsTheLineAtTheSameHeight(top: CGFloat, isAnimated: Bool) async throws {
        let store = try StationLibrary.bundled()
        let content = try await Self.content(Self.kyoto, from: store)
        let journey = StationJourney(content: content, store: store)
        let window = try Host.show(
            HostedScreenTests.screen(StationJourneyView(journey: journey, isAnimated: isAnimated), store: store)
        )
        try await Host.settle()
        for steps in [1, 1, -1] {
            let page = try #require(journey.pages.first)
            let departure = try Self.departure(page.content, line: Self.kyotoLine, steps: steps)
            let next = try #require(await journey.content(for: departure.stop))
            journey.enter(next, by: departure, top: top)
            #expect(journey.isChangingPage)
            try await Self.until { !journey.isChangingPage }
            let shown = try #require(journey.pages.first)
            #expect(shown.content.detail.id == departure.stop.station.id)
            let landed = try #require(shown.pin.tops[Self.kyotoLine])
            #expect(abs(landed - top) < 1)
            try await Host.settle()
            let settled = try #require(shown.pin.tops[Self.kyotoLine])
            #expect(abs(settled - top) < 1)
        }
        window.isHidden = true
    }

    @Test func aStationThatHidesTheLineStillShowsItWhenYouArriveAlongIt() async throws {
        let store = try StationLibrary.bundled()
        let from = try await Self.content("Q636845", from: store)
        let departure = try Self.departure(from, line: Self.yamanote, steps: 1)
        #expect(departure.stop.station.id == "Q801503")
        let tabata = try await Self.content("Q801503", from: store)
        let arrived = tabata.arriving(by: departure)
        let line = try #require(arrived.lines.first { $0.id == Self.yamanote })
        #expect(line.stretch.isHere(line.stretch.focus))
        #expect(arrived.ownLineCount == tabata.ownLineCount)
    }

    @Test func aStationWithoutTheLineGetsItAtItsOldPlaceWithoutCountingIt() async throws {
        let from = try await Self.content("Q636845", from: try StationLibrary.bundled())
        let departure = try Self.departure(from, line: Self.yamanote, steps: 1)
        let bare = StationContent(
            detail: StationScreenTests.bare, lines: StationSample.lines, fact: nil, history: HistorySample.empty,
            places: []
        )
        let arrived = bare.arriving(by: departure)
        #expect(arrived.lines.count == StationSample.lines.count + 1)
        #expect(arrived.lines[min(departure.place, StationSample.lines.count)].id == Self.yamanote)
        #expect(arrived.ownLineCount == bare.ownLineCount)
    }

    @Test func theBundledLoopLinesGoAround() async throws {
        let store = try StationLibrary.bundled()
        let tokyo = try await Self.content("Q283196", from: store)
        let departure = try Self.departure(tokyo, line: Self.yamanote, steps: -1)
        #expect(departure.stop.station.id == "Q801655")
        let kyobashi = try await Self.content("Q1073400", from: store)
        #expect(try Self.departure(kyobashi, line: "Q1142127-jr-west", steps: -1).stop.station.id == "Q1131330")
    }

    @Test func leavingNeedsTheStationAndTheHeightOfTheLine() async throws {
        let store = FakeStationStore()
        let content = try await Self.content(Self.kyoto, from: store)
        let departure = try Self.departure(content, line: "jr-kyoto", steps: 1)
        let lost = await StationWalk.alone(content).leave(by: departure)
        #expect(!lost)
        let journey = StationJourney(content: content, store: store)
        let walk = StationWalk(journey: journey, page: try #require(journey.pages.first))
        let unplaced = await walk.leave(by: departure)
        #expect(!unplaced)
        let router = Router()
        let leave = walk.leaving(orOpen: router.open(stop:))
        let opened = await leave(departure)
        #expect(!opened)
        #expect(router.path == [.station(departure.stop.station.id)])
        walk.page.pin.tops["jr-kyoto"] = 300
        let left = await leave(departure)
        #expect(left)
        #expect(router.path.count == 1)
        #expect(journey.pages.map(\.id) == [0, 1])
        #expect(journey.pages.last?.arrival?.openLines == ["jr-kyoto"])
    }

    @Test func theLinesSectionTellsWhichLineYouLeaveBy() async throws {
        let left = Box<[StationDeparture]>([])
        let section = StationLinesSection(
            lines: .constant(StationSample.lines), otherLines: nil, open: ["nara"],
            actions: StationLineActions(
                onDepart: { _ in },
                onLeave: { departure in
                    left.value.append(departure)
                    return true
                },
                onOpenPage: { _ in }
            )
        )
        let stop = try #require(StationSample.lines.last?.stretch.stops.last)
        let known = await section.leave("nara", for: stop)
        let unknown = await section.leave("none", for: stop)
        #expect(known)
        #expect(!unknown)
        #expect(left.value.map(\.place) == [1])
        #expect(left.value.first?.openLines == ["nara"])
    }

    @Test func actionsThatDoNothingLetTheDotLeave() async throws {
        let content = try await Self.content(Self.kyoto, from: FakeStationStore())
        let departure = try Self.departure(content, line: "jr-kyoto", steps: 1)
        let actions = StationLineActions.none
        actions.onDepart(departure.stop)
        actions.onOpenPage(departure.line.id)
        let left = await actions.onLeave(departure)
        #expect(left)
    }

    @Test func aTapOnAStopOpensItsPlaceOnTheLine() throws {
        let stretch = try #require(StationSample.lines.first).stretch
        let opened = Box<[Int]>([])
        StretchStopCell(cell: stretch.cell(at: 2), color: .blue, onOpen: { opened.value.append($0) }).open()
        #expect(opened.value == [2])
    }
}

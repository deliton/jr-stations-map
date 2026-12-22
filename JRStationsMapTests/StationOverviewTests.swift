import SwiftUI
import Testing

@testable import JRStationsMap

@MainActor
@Suite(.serialized)
struct StationOverviewTests {
    @Test func everySectionAndLinkOfTheOverviewRenders() async throws {
        let full = StationContent(
            detail: StationSample.kyoto, lines: StationSample.lines, fact: nil, history: HistorySample.kyoto,
            places: ExploreSample.kyoto
        )
        let empty = StationContent(
            detail: StationScreenTests.bare, lines: [], fact: nil, history: HistorySample.empty, places: []
        )
        let window = try Host.show(
            VStack {
                StationOverview(content: full, isAnimated: false)
                StationOverview(content: full, isAnimated: false, section: Segment.history.id)
                StationOverview(content: full, isAnimated: false, section: Segment.explore.id)
                StationOverview(content: empty, isAnimated: false)
            }
            .environment(Router())
        )
        try await Host.settle()
        window.isHidden = true
    }

    @Test func navCardsSwitchTheSection() {
        let section = Box(Segment.overview.id)
        let links = StationLinks(content: StationSample.content, section: section.binding)
        links.showExplore()
        #expect(section.value == Segment.explore.id)
        links.showHistory()
        #expect(section.value == Segment.history.id)
    }

    @Test func theRouterOpensStationsFromIdsAndStops() throws {
        let router = Router()
        router.open(.station("Q801046"))
        let stop = try #require(StationSample.lines.first?.stretch.stops.last)
        router.open(stop: stop)
        #expect(router.path == [.station("Q801046"), .station(stop.station.id)])
    }

    @Test func stepButtonsAndStopsAct() throws {
        let item = try #require(StationSample.lines.first)
        let stretch = Box(item.stretch)
        let view = LineStretchView(lineID: item.id, color: item.color, stretch: stretch.binding, onOpen: { _ in })
        view.forward()
        #expect(stretch.value.focus == 2)
        view.back()
        #expect(stretch.value.focus == 1)
        var opened: [String] = []
        let slot = try #require(item.stretch.slots.last)
        StretchSlotView(slot: slot, color: item.color) { opened.append($0.station.id) }.open()
        let empty = StretchSlotView(
            slot: StretchSlot(role: .next, stop: nil, hasLineBefore: false, hasLineAfter: false, isHere: false),
            color: item.color
        ) { opened.append($0.station.id) }
        empty.open()
        #expect(opened == [slot.stop?.station.id])
    }

    @Test func stretchesAtBothEndsRender() async throws {
        let item = try #require(StationSample.lines.first)
        var end = item.stretch
        for _ in 0..<5 {
            end.stepForward()
        }
        var start = item.stretch
        start.stepBack()
        let window = try Host.show(
            VStack {
                LineStretchView(lineID: "end", color: item.color, stretch: .constant(end)) { _ in }
                LineStretchView(lineID: "start", color: item.color, stretch: .constant(start)) { _ in }
            }
        )
        try await Host.settle()
        window.isHidden = true
    }

    @Test func linesSectionOpensAndClosesRows() {
        let section = StationLinesSection(lines: .constant(StationSample.lines), otherLines: nil) { _ in }
        section.setOpen("jr-kyoto", true)
        section.setOpen("jr-kyoto", false)
        let binding = section.openBinding("nara")
        binding.wrappedValue = true
        #expect(StationLineItem(profile: LineProfile(line: StationSample.naraLine, stops: []), stationID: "x") == nil)
    }

    @Test func anotherCompanysLineWithoutAnOperatorNameStillReads() throws {
        let line = OtherLine(operatorName: nil, lineName: LocalizedText(japanese: "烏丸線", english: "Karasuma Line"))
        let text = try #require(StationFacts.otherLines([line]))
        #expect(text.japanese == "この駅にはほかに烏丸線も乗り入れています。")
        #expect(text.english == "Also at this station: Karasuma Line.")
    }
}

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

    @Test func theRouterOpensStationsAndLines() throws {
        let router = Router()
        router.open(.station("Q801046"))
        let stop = try #require(StationSample.lines.first?.stretch.stops.last)
        router.open(stop: stop)
        router.openLine("jr-kyoto")
        #expect(router.path == [.station("Q801046"), .station(stop.station.id), .line("jr-kyoto")])
    }

    @Test func linesSectionOpensAndClosesRows() {
        let section = StationLinesSection(
            lines: .constant(StationSample.lines), otherLines: nil, actions: .none
        )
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

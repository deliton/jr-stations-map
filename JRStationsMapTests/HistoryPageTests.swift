import Foundation
import Testing

@testable import JRStationsMap

struct HistoryPageTests {
    static let kyoto = StationSample.kyotoSummary.name

    @Test(arguments: [
        ("1934年、室戸台風で区役所が倒壊した。", 1934),
        ("794年に都が移る。", 794),
        ("1945年8月9日、空襲を受ける。", 1945),
    ])
    func aHighlightThatStartsWithAYearIsDated(text: String, year: Int) {
        #expect(HistoryPage.leadingYear(text) == year)
    }

    @Test(arguments: ["平安時代末期に下辺と呼ばれた。", "12年間続いた。", "２０２０年に開業。", "19340年", "1934", ""])
    func otherHighlightsHaveNoYear(text: String) {
        #expect(HistoryPage.leadingYear(text) == nil)
    }

    @Test func theTimelineMixesStationAndCityEventsByYear() {
        let page = HistorySample.page
        #expect(page.events.map(\.years.start) == [1877, 1889, 1934, 1964, 1997])
        #expect(page.events[2].text.japanese.hasPrefix("1934年"))
        #expect(page.hasTimeline)
    }

    @Test func aStationEventComesBeforeACityEventOfTheSameYear() {
        let station = [HistoryEvent(year: 1889, text: LocalizedText(japanese: "駅", english: "Station"), sourceID: "S1")]
        let town = [TimelineEvent(years: YearSpan(start: 1889), text: LocalizedText(japanese: "町", english: "Town"))]
        let events = HistoryPage.timeline(station: station, town: town)
        #expect(events.map(\.text.japanese) == ["駅", "町"])
    }

    @Test func undatedHighlightsBecomeCuriosities() {
        let curiosities = HistorySample.page.curiosities
        #expect(curiosities.map(\.id) == [0, 2])
        #expect(curiosities.first?.title?.english == "The lower side of the capital")
        #expect(curiosities.last?.title == nil)
    }

    @Test func thePageCreditsTheStationArticleAndTheCitedTownArticles() {
        #expect(HistoryPage.sources(of: HistorySample.kyoto).map(\.title) == ["京都駅", "下京区"])
        let uncited = TownHistory(
            id: "t", name: StationSample.town.name, events: [], highlights: [], sources: [StationSample.source]
        )
        let history = StationHistory(events: [], glossary: [], sources: [], town: uncited)
        #expect(HistoryPage.sources(of: history).isEmpty)
        #expect(HistoryPage.sources(of: HistorySample.plain) == [HistorySample.stationSource])
    }

    @Test func theHeaderComesFromTheStoryAndNamesTheStation() throws {
        let header = try #require(HistorySample.page.header)
        #expect(header.kicker == LocalizedText(japanese: "京都駅周辺", english: "Around Kyōto Station"))
        #expect(header.title?.english == "Twelve centuries south of the palace")
        #expect(header.intro != nil)
        #expect(HistorySample.page.today?.english.contains("1997") == true)
    }

    @Test func aStoryWithOnlyTheTodayTextHasNoHeader() {
        let today = LocalizedText(japanese: "現在", english: "Today")
        let story = StationStory(title: nil, intro: nil, today: today)
        #expect(HistoryPage.header(story: story, station: Self.kyoto) == nil)
        #expect(HistoryPage.header(story: nil, station: Self.kyoto) == nil)
        #expect(StationStory(title: nil, intro: nil, today: nil) == nil)
    }

    @Test func missingPartsLeaveTheirSectionsOut() {
        let page = HistoryPage(history: HistorySample.plain, station: Self.kyoto)
        #expect(page.header == nil)
        #expect(page.today == nil)
        #expect(page.glossary.isEmpty)
        #expect(page.curiosities.isEmpty)
        #expect(page.events.count == 3)
        let empty = HistoryPage(history: HistorySample.empty, station: Self.kyoto)
        #expect(!empty.hasTimeline)
        #expect(HistorySample.empty.isEmpty)
    }

    @Test func glossaryTermsKeepTheirExplanation() {
        let terms = HistorySample.page.glossary
        #expect(terms.map(\.term.japanese) == ["下京", "町家"])
        #expect(terms.first?.definition.english.hasPrefix("The lower city") == true)
        #expect(terms.last?.term.english == "町家")
    }

    @Test func theHistoryTabIsOfferedOnlyWhenThereIsHistory() {
        #expect(Segment.sections(hasHistory: true).map(\.id) == ["overview", "history", "explore"])
        #expect(Segment.sections(hasHistory: false).map(\.id) == ["overview", "explore"])
    }
}

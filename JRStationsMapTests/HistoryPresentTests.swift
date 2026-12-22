import Foundation
import Testing

@testable import JRStationsMap

@MainActor
struct HistoryPresentTests {
    static let english = Locale(identifier: "en_US")
    static let japanese = Locale(identifier: "ja_JP")

    static func history(_ years: [Int], today: LocalizedText? = nil) -> StationHistory {
        let events = years.map { year in
            HistoryEvent(
                year: year, text: LocalizedText(japanese: "\(year)の出来事", english: "Event of \(year)"), sourceID: "S1"
            )
        }
        return StationHistory(
            events: events, glossary: [], sources: [], town: nil,
            story: StationStory(title: nil, intro: nil, today: today)
        )
    }

    @Test func theTodayTextClosesTheTimelineAndEveryEventStays() {
        let moments = HistorySample.page.timeline(for: Self.english, in: 2026)
        #expect(moments.past.map(\.years.start) == [1877, 1889, 1934, 1964, 1997])
        #expect(moments.present?.isNow == true)
        #expect(moments.present?.text.english.contains("Hiroshi Hara") == true)
        #expect(moments.upcoming.isEmpty)
    }

    @Test func withoutATodayTextTheLatestEventMovesIntoTheCardWithItsYear() throws {
        let page = HistoryPage(history: Self.history([1912, 1987, 2005]))
        let moments = page.timeline(for: Self.english, in: 2026)
        #expect(moments.past.map(\.years.start) == [1912, 1987])
        let present = try #require(moments.present)
        #expect(!present.isNow)
        #expect(present == .latest(page.events[2]))
        #expect(present.text.english == "Event of 2005")
    }

    @Test func aPlannedEventIsNeverThePresent() {
        let moments = HistoryPage(history: Self.history([1912, 2024, 2027])).timeline(for: Self.japanese, in: 2026)
        #expect(moments.past.map(\.years.start) == [1912])
        #expect(moments.present?.text.japanese == "2024の出来事")
        #expect(moments.upcoming.map(\.years.start) == [2027])
    }

    @Test func aTodayTextThatIsOnlyInJapaneseIsNotShownInEnglish() {
        let today = LocalizedText(japanese: "現在の駅舎", translation: nil)
        let page = HistoryPage(history: Self.history([1912, 2005], today: today))
        #expect(page.timeline(for: Self.japanese, in: 2026).present == .today(today))
        #expect(page.timeline(for: Self.english, in: 2026).present?.isNow == false)
        let alone = HistoryPage(history: Self.history([], today: today))
        #expect(alone.timeline(for: Self.english, in: 2026).present == .today(today))
    }

    @Test func aHistoryWithNoDatesHasNoCard() {
        let page = HistoryPage(history: HistorySample.empty)
        #expect(page.timeline(for: Self.english) == HistoryMoments(past: [], present: nil))
        #expect(HistoryPage.currentYear >= 2026)
    }

    @Test func theHeaderUsesTheStoryAndNamesTheStation() {
        let header = HistoryHeader(story: HistorySample.story, detail: StationSample.kyoto)
        #expect(header.kicker == LocalizedText(japanese: "京都駅周辺", english: "Around Kyōto Station"))
        #expect(header.title.english == "Twelve centuries south of the palace")
        #expect(header.intro.english.hasPrefix("The station sits near"))
    }

    @Test func withoutAStoryTheHeaderShowsTheStationAndItsDescription() {
        let header = HistoryHeader(story: nil, detail: StationSample.kyoto)
        #expect(header.kicker == LocalizedText(japanese: "京都市下京区", english: "Shimogyō-ku, Kyoto"))
        #expect(header.title == StationSample.kyotoSummary.name)
        #expect(header.intro == StationSample.kyoto.about)
        let bare = HistoryHeader(story: nil, detail: StationScreenTests.bare)
        #expect(bare.title.english == "Some Station")
        #expect(bare.intro.japanese.isEmpty)
    }

    @Test func aStoryWithoutItsEnglishKeepsEachLanguageWhole() {
        let story = StationStory(
            title: LocalizedText(japanese: "宿場の歴史", translation: nil),
            intro: LocalizedText(japanese: "宿場町として栄えた。", translation: nil),
            today: nil
        )
        let header = HistoryHeader(story: story, detail: StationSample.kyoto)
        #expect(header.kicker == LocalizedText(japanese: "京都駅周辺", english: "Shimogyō-ku, Kyoto"))
        #expect(header.title == LocalizedText(japanese: "宿場の歴史", english: "Kyōto Station"))
        #expect(header.intro.japanese == "宿場町として栄えた。")
        #expect(header.intro.english == "Kyōto Station is a station in Shimogyō-ku, Kyoto.")
    }
}

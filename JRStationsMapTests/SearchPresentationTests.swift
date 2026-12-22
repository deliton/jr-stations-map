import Foundation
import Testing

@testable import JRStationsMap

struct SearchPresentationTests {
    static let lines = [
        LineSample.kyotoLine, LineSample.biwakoLine, LineSample.naraLine, LineSample.kobeLine, LineSample.suigunLine,
    ]

    @Test func stationMetaNamesThreeLinesAndCountsTheRest() {
        let meta = SearchMeta.lines(Self.lines)
        #expect(meta?.english == "JR Kyoto Line · Biwako Line · Nara Line · 2 more")
        #expect(meta?.japanese == "JR京都線 · 琵琶湖線 · 奈良線 · ほか2路線")
        #expect(SearchMeta.lines(Array(Self.lines.prefix(2)))?.english == "JR Kyoto Line · Biwako Line")
        #expect(SearchMeta.lines([]) == nil)
    }

    @Test func aStationWithoutLinesFallsBackToItsCity() {
        let result = SearchResult(station: PreviewData.kyotoSummary)
        #expect(result.meta == PreviewData.kyotoSummary.city)
        #expect(result.lines.isEmpty)
        let served = SearchResult(station: PreviewData.kyotoSummary, lines: [LineSample.naraLine])
        #expect(served.meta.english == "Nara Line")
        #expect(served.lines.map(\.name) == [LineSample.naraLine.name])
    }

    @Test func linesWithTheSameNameShowOneChip() {
        let chips = SearchMeta.chips([LineSample.tokaidoLine, LineSample.tokaidoLine, LineSample.naraLine])
        #expect(chips.map(\.name.japanese) == ["東海道本線", "奈良線"])
    }

    @Test(arguments: [
        ("view", "View"), ("food", "Food"), ("museum", "Museum"), ("shrine", "Shrine"), ("castle", "Castle"),
        ("garden", "Garden"), ("temple", "Temple"), ("other", "Temple"),
    ])
    func placeCategoriesHaveANameInBothLanguages(category: String, english: String) {
        #expect(SearchMeta.category(category).english == english)
        #expect(!SearchMeta.category(category).japanese.isEmpty)
    }

    @Test func placeMetaAddsTheCityWhenKnown() {
        let city = LocalizedText(japanese: "京都市南区", english: "Minami-ku, Kyoto")
        let hit = PlaceSearchHit(id: "P1", category: "temple", name: city, city: city)
        #expect(SearchMeta.place(hit) == LocalizedText(japanese: "寺院 · 京都市南区", english: "Temple · Minami-ku, Kyoto"))
        let bare = PlaceSearchHit(id: "P2", category: "view", name: city, city: nil)
        #expect(SearchMeta.place(bare).english == "View")
        #expect(SearchResult(place: bare).route == .place("P2"))
    }

    @Test func openStreetMapIsCreditedOnceWhenAResultComesFromIt() {
        let osm = PlaceSearchHit(id: "osm:node/1", category: "food", name: PreviewData.kyotoSummary.name, city: nil)
        let wikidata = PlaceSearchHit(id: "Q1", category: "view", name: PreviewData.kyotoSummary.name, city: nil)
        let mixed = SearchResults(query: "x", stations: [], lines: [], places: [osm, wikidata, osm])
        #expect(SearchMeta.credits(for: mixed).lines.map(\.kind) == [.openStreetMap])
        let plain = SearchResults(query: "x", stations: [], lines: [], places: [wikidata])
        #expect(SearchMeta.credits(for: plain).isEmpty)
        #expect(ScreenCredits.openStreetMapCopyright?.host() == "www.openstreetmap.org")
    }

    @Test func resultsShowTheDistanceOnlyWhenThePositionIsKnown() {
        let near = SearchGroup.groups(for: SearchSample.kyoto, from: SearchSample.nearKyoto)
        #expect(near.first { $0.id == "stations" }?.results.first?.trailing == .meters(420))
        #expect(near.first { $0.id == "places" }?.results.first?.trailing == .meters(210))
        #expect(near.first { $0.id == "lines" }?.results.first?.trailing == nil)
        let unknown = SearchGroup.groups(for: SearchSample.kyoto).flatMap(\.results)
        #expect(unknown.allSatisfy { $0.trailing == nil })
    }

    @Test func stationGroupsUseTheLinesFoundWithTheResults() {
        var results = SearchResults(query: "kyo", stations: [PreviewData.kyotoSummary], lines: [], places: [])
        results.stationLines = [PreviewData.kyotoSummary.id: [LineSample.kyotoLine]]
        let station = SearchGroup.groups(for: results).first?.results.first
        #expect(station?.meta.english == "JR Kyoto Line")
        #expect(station?.route == .station(PreviewData.kyotoSummary.id))
    }
}

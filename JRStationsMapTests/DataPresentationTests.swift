import SwiftUI
import Testing

@testable import JRStationsMap

struct DataPresentationTests {
    @Test(arguments: [
        ("temple", PlaceCategory.temple, PinLayer.history),
        ("shrine", .shrine, .history),
        ("castle", .castle, .history),
        ("garden", .garden, .history),
        ("view", .view, .sights),
        ("museum", .museum, .sights),
        ("food", .food, .sights),
        ("park", .park, .sights),
        ("nature", .nature, .sights),
        ("onsen", .onsen, .sights),
        ("leisure", .leisure, .sights),
        ("roadside", .roadside, .sights),
        ("historic", .historic, .history),
        ("other", .temple, .history),
    ])
    func placeKindsFollowTheDataCategory(data: String, category: PlaceCategory, layer: PinLayer) {
        let kind = PlaceKind(data)
        #expect(kind.category == category)
        #expect(kind.layer == layer)
    }

    @Test(arguments: [
        ("temple", ImageResource.temple), ("shrine", .toriiAlt), ("castle", .pagoda), ("garden", .pagoda),
        ("view", .tower), ("museum", .museum), ("food", .ramen), ("park", .tree),
        ("nature", .tree), ("onsen", .onsen), ("leisure", .ferrisWheel), ("roadside", .signpost), ("historic", .pagoda),
    ])
    func placeKindsHaveTheIconOfTheirCategory(data: String, icon: ImageResource) {
        #expect(PlaceKind(data).icon == icon)
        #expect(PlaceKind(data).category.icon == icon)
    }

    @Test func linesKeepTheirColourAndKind() {
        let line = RailLine(PreviewData.naraLineSummary)
        #expect(line.color == LineColor.color("B67C2B"))
        #expect(!line.isShinkansen)
        #expect(PreviewData.naraLineSummary.direction == LocalizedText(japanese: "京都 → 奈良", english: "Kyōto → Nara"))
    }

    @Test func aLineWithoutEndsShowsItsCompany() {
        let line = StationLibraryTests.line(id: "x", name: "x")
        #expect(line.direction == line.operatorName)
    }

    @Test func searchGroupsSkipEmptyKindsAndCarryRoutes() {
        let place = PlaceSearchHit(id: "Q1", category: "view", name: PreviewData.kyotoSummary.name, city: nil)
        let results = SearchResults(
            query: "kyo", stations: [PreviewData.kyotoSummary], lines: [], places: [place]
        )
        let groups = SearchGroup.groups(for: results)
        #expect(groups.map(\.id) == ["stations", "places"])
        #expect(groups.flatMap(\.results).map(\.route) == [.station("Q801046"), .place("Q1")])
        #expect(groups.first?.results.first?.id == "station/Q801046")
        let line = SearchResult(line: PreviewData.naraLineSummary)
        #expect(line.route == .line("Q1157044-jr-west"))
        #expect(SearchGroup.groups(for: .none("x")).isEmpty)
    }

    @MainActor @Test func creditRowsAddTheFetchDate() async throws {
        let dataset = try await StationLibrary.bundled().dataset()
        let rows = CreditsShell.rows(for: dataset)
        #expect(rows.count == DataSource.allCases.count + 1)
        #expect(rows.last?.value == CreditsShell.day(try #require(dataset.fetchedOn)))
        let undated = DatasetInfo(schemaVersion: 4, fetchedOn: nil, stationCount: 0, placeCount: 0)
        #expect(CreditsShell.rows(for: undated) == DataSource.allCases.map(\.credit))
    }

    @Test(arguments: DataSource.allCases)
    func everySourceIsNamedInBothLanguages(source: DataSource) {
        let credit = source.credit
        #expect(credit.key.japanese.contains { !$0.isASCII })
        #expect(credit.key.english.allSatisfy { $0.isASCII })
        #expect(credit.value.japanese != credit.value.english)
    }

    @Test func theSourcesCreditWikipedia() {
        let texts = DataSource.texts.credit.value
        #expect(texts.japanese.contains("ウィキペディア"))
        #expect(texts.english.contains("Wikipedia") && texts.english.contains("CC BY-SA 4.0"))
    }

    @Test func theFetchDateIsWrittenOutInEachLanguage() {
        let day = CreditsShell.day("2026-12-21")
        #expect(day.japanese == "2026年12月21日")
        #expect(day.english == "21 December 2026")
        #expect(CreditsShell.day("soon") == LocalizedText(japanese: "soon", english: "soon"))
    }

    @Test func missingStoreHasNothing() async throws {
        let store = MissingStore()
        await #expect(throws: StationDatabaseError.open("missing")) { try await store.dataset() }
        #expect(try await store.station(id: "x") == nil)
        #expect(try await store.history(stationID: "x").isEmpty)
        #expect(try await store.places(near: "x").isEmpty)
        #expect(try await store.place(id: "x") == nil)
        #expect(try await store.line(id: "x") == nil)
        #expect(try await store.search("x").isEmpty)
        #expect(try await store.mapPlaces(.history, in: MapPlacesTests.close, limit: 1).isEmpty)
        #expect(try await store.nearestStations(to: PreviewData.kyotoSummary.coordinate, limit: 1).isEmpty)
    }

    @Test func photoRequestsNameTheAppAndRejectErrors() throws {
        let url = try #require(URL(string: "https://upload.wikimedia.org/a.jpg"))
        #expect(PhotoDownload.request(for: url).value(forHTTPHeaderField: "User-Agent") == PhotoDownload.userAgent)
        let success = try #require(HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil))
        let missing = try #require(HTTPURLResponse(url: url, statusCode: 404, httpVersion: nil, headerFields: nil))
        try PhotoDownload.check(success)
        #expect(throws: PhotoStoreError.badResponse(404)) { try PhotoDownload.check(missing) }
    }
}

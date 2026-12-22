import Foundation
import SwiftUI
import Testing

@testable import JRStationsMap

struct FakeStoreError: Error {}

struct FakeStationStore: StationStore {
    var detail: StationDetail? = StationSample.kyoto
    var town: TownHistory? = StationSample.town
    var profiles: [LineProfile] = [
        LineProfile(line: StationSample.kyotoLine, stops: StationSample.stops(StationSample.kyotoLineStops))
    ]
    var fails = false
    var onStation: @Sendable () async -> Void = {}

    func dataset() async throws -> DatasetInfo {
        DatasetInfo(schemaVersion: 3, fetchedOn: nil, attribution: nil, stationCount: 1, placeCount: 0)
    }

    func station(id: String) async throws -> StationDetail? {
        if fails { throw FakeStoreError() }
        await onStation()
        return detail
    }

    func history(stationID: String) async throws -> StationHistory {
        StationHistory(events: [], glossary: [], sources: [], town: town)
    }

    func places(near stationID: String) async throws -> [PlaceSummary] {
        []
    }

    func mapPlaces(_ layer: PinLayer, in area: StationArea, limit: Int) async throws -> [MapPlaceRecord] { [] }

    func place(id: String) async throws -> PlaceDetail? {
        nil
    }

    func line(id: String) async throws -> LineProfile? {
        profiles.first { $0.line.id == id }
    }

    func search(_ query: String) async throws -> SearchResults {
        .none(query)
    }

    func nearestStations(to coordinate: Coordinate, limit: Int) async throws -> [NearbyStation] {
        guard let detail else { return [] }
        return [NearbyStation(station: detail.summary, meters: 100)]
    }
}

@MainActor
@Suite(.serialized)
struct StationScreenTests {
    static let kyoto = "Q801046"

    @Test func loadsTheStationWithItsLinesAndTownFact() async throws {
        let content = try #require(try await StationContent.load(id: Self.kyoto, from: FakeStationStore()))
        #expect(content.detail.id == Self.kyoto)
        #expect(content.hasHistory)
        #expect(!content.hasPlaces)
        #expect(content.fact?.town.japanese == "下京区")
        #expect(content.lines.map(\.id) == ["jr-kyoto"])
        #expect(content.lines.first?.stretch.here == 1)
    }

    @Test func aStationThatIsNotThereLoadsNothing() async throws {
        #expect(try await StationContent.load(id: "Q0", from: FakeStationStore(detail: nil)) == nil)
        #expect(try await StationContent.load(id: Self.kyoto, from: nil) == nil)
    }

    @Test func aFailingStoreThrows() async {
        await #expect(throws: FakeStoreError.self) {
            try await StationContent.load(id: Self.kyoto, from: FakeStationStore(fails: true))
        }
    }

    @Test func theBundledKyotoStationHasItsJRLinesFromHere() async throws {
        let content = try #require(try await StationContent.load(id: Self.kyoto, from: try StationLibrary.bundled()))
        let names = content.lines.map(\.name.japanese)
        #expect(names.contains("JR京都線"))
        #expect(names.contains("嵯峨野線"))
        #expect(!names.contains("東海道本線"))
        #expect(content.lines.allSatisfy { $0.stretch.stops[$0.stretch.here].station.id == Self.kyoto })
        #expect(content.fact != nil)
        #expect(StationFacts.otherLines(content.detail.otherLines) != nil)
    }

    @Test func theBundledMaibaraStationShowsJRCentralsTokaidoLineInItsLinesFromHere() async throws {
        let content = try #require(try await StationContent.load(id: "Q801158", from: try StationLibrary.bundled()))
        let ids = content.lines.map(\.id)
        #expect(ids.contains("Q1190152-jr-central"))
        #expect(ids.contains("Q804135-jr-west"))
        #expect(!ids.contains("Q1190152-jr-west"))
        #expect(content.lines.allSatisfy { $0.stretch.stops[$0.stretch.here].station.id == "Q801158" })
    }

    @Test func statsShowOnlyWhatIsKnown() {
        let full = StationFacts.stats(for: StationSample.kyoto, lineCount: 2)
        #expect(full.map(\.id) == ["opened", "building", "jr-lines"])
        let bare = StationFacts.stats(for: Self.bare, lineCount: 0)
        #expect(bare.isEmpty)
    }

    @Test func titleLinesNameThePlaceReadingAndCompanies() {
        let subtitle = StationFacts.subtitle(for: StationSample.kyoto)
        #expect(subtitle.japanese == "きょうとえき · JR東海・JR西日本")
        #expect(subtitle.english == "きょうとえき · JR Central and JR West")
        #expect(StationFacts.eyebrow(for: StationSample.kyoto).english == "Shimogyō-ku, Kyoto")
        #expect(StationFacts.eyebrow(for: Self.bare) == Self.bare.summary.name)
        #expect(StationFacts.subtitle(for: Self.bare).japanese.isEmpty)
    }

    @Test func otherCompaniesLinesAreOneSentence() throws {
        let text = try #require(StationFacts.otherLines(StationSample.kyoto.otherLines))
        #expect(text.japanese == "この駅にはほかに京都市烏丸線も乗り入れています。")
        #expect(text.english == "Also at this station: Kyoto City Karasuma Line.")
        #expect(StationFacts.otherLines([]) == nil)
    }

    @Test func aTownWithoutHighlightsHasNoFact() {
        let quiet = TownHistory(id: "t", name: StationSample.town.name, events: [], highlights: [], sources: [])
        #expect(TownFact(town: quiet) == nil)
        #expect(TownFact(town: nil) == nil)
        #expect(TownFact(town: StationSample.town)?.source?.license == "CC BY-SA 4.0")
    }

    @Test(arguments: [
        ("この区間の%lld駅目（全%lld駅）", "Stop %1$lld of %2$lld on this stretch"),
        ("ご存じですか？", "Did you know?"),
        ("起点", "Start of line"),
    ])
    func screenTextIsTranslated(key: String, english: String) throws {
        let bundle = try AppStrings.bundle("en")
        #expect(bundle.localizedString(forKey: key, value: "missing", table: nil) == english)
    }

    @Test func screenRendersTheOverviewForEachStore() async throws {
        let stores: [(any StationStore)?] = [FakeStationStore(), FakeStationStore(detail: nil), FailingStore(), nil]
        for store in stores {
            let window = try Host.show(
                HostedScreenTests.screen(StationScreen(id: Self.kyoto, isAnimated: false), store: store)
            )
            try await Host.settle()
            window.isHidden = true
        }
    }

    @Test func lineRowsOpenAndStepAlongTheLine() async throws {
        let lines = Box(StationSample.lines)
        let isOpen = Box(false)
        let opened = Box<[String]>([])
        let left = Box<[String]>([])
        let row = StationLineRow(
            line: lines.binding[0], isOpen: isOpen.binding, showsDivider: true, onDepart: { _ in },
            onLeave: { line, stop in
                left.value += [line, stop.station.id]
                return true
            },
            onOpenPage: { opened.value.append($0) }
        )
        row.toggle()
        #expect(isOpen.value)
        row.openPage()
        #expect(opened.value == ["jr-kyoto"])
        let stop = try #require(lines.value[0].stretch.stop(at: 2))
        #expect(await row.leave(for: stop))
        #expect(left.value == ["jr-kyoto", stop.station.id])
        lines.value[0].stretch.depart(to: 2, leaving: true)
        row.openPage()
        #expect(opened.value == ["jr-kyoto"])
        lines.value[0].stretch.returnHere()
        let window = try Host.show(
            VStack {
                row
                StationLinesSection(
                    lines: lines.binding, otherLines: nil, open: ["jr-kyoto"], actions: .none
                )
                LineDirections(start: nil, end: nil)
                LineEnd(stop: nil, arrow: .leading)
                LineEnd(stop: nil, arrow: .trailing)
            }
        )
        try await Host.settle()
        window.isHidden = true
    }

    @Test func photosShowWithTheirCredit() async throws {
        let photo = Photo(
            id: "kyoto.jpg", caption: nil, url: URL(filePath: "/kyoto.jpg"), largeURL: nil, width: 4, height: 3,
            author: "663highland", license: "CC BY-SA 4.0", sourceURL: URL(string: "https://commons.wikimedia.org")
        )
        let bare = Photo(
            id: "b.jpg", caption: nil, url: URL(filePath: "/b.jpg"), largeURL: nil, width: 4, height: 3,
            author: "someone", license: "CC0", sourceURL: nil
        )
        let window = try Host.show(
            HostedScreenTests.screen(
                VStack {
                    StationPhotoHero(photos: [photo, bare])
                    StationPhotoHero(photos: [photo])
                    CreditsFooter(credits: ScreenCredits(photos: [photo, bare]))
                },
                store: nil,
                photos: Fresh.photos()
            )
        )
        try await Host.settle()
        window.isHidden = true
    }

    static let bare = StationDetail(
        summary: StationSummary(
            id: "x", name: LocalizedText(japanese: "某駅", english: "Some Station"), reading: nil,
            coordinate: Coordinate(latitude: 35, longitude: 135), city: nil
        ),
        prefecture: nil, opened: nil, buildingYear: nil, about: nil, codes: [], operators: [], lines: [],
        otherLines: [], photos: []
    )
}

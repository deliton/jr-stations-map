import Foundation
import SwiftUI
import Testing

@testable import JRStationsMap

final class FakeAuthorizer: LocationAuthorizing {
    private(set) var requests = 0

    func requestWhenInUseAuthorization() {
        requests += 1
    }
}

@MainActor
struct ScreenActionTests {
    @Test func usingTheLocationAsksAndMovesOn() {
        let authorizer = FakeAuthorizer()
        let done = Box(false)
        let screen = LocationPermissionScreen(
            onDone: { done.value = true }, permission: LocationPermission(manager: authorizer))
        screen.useLocation()
        #expect(authorizer.requests == 1)
        #expect(done.value)
    }

    @Test func lineStopsAndPlaceStationsOpenTheirStation() {
        let opened = Box<Route?>(nil)
        let stop = LineSample.nara.stops[1]
        let position = LineStopPosition(index: 1, count: 3)
        LineStopRow(stop: stop, color: .blue, position: position) { opened.value = $0 }.select()
        #expect(opened.value == .station("Q1044897"))
        let link = LineLinkRow(line: LineSample.kyotoLine, detail: LineSample.kyotoLine.name, identifier: "x") {
            opened.value = $0
        }
        link.open()
        #expect(opened.value == .line(LineSample.kyotoID))
        let place = PlaceStation(station: PreviewData.kyotoSummary, walkMinutes: 15)
        PlaceStationRow(item: PlaceStationItem(link: place, lines: [])) { opened.value = $0 }.select()
        #expect(opened.value == .station("Q801046"))
        CreditsButton(kind: .small) { opened.value = $0 }.select()
        #expect(opened.value == .credits)
    }

    @Test func thePlaceButtonsOpenGoogleMapsAndTheWebsite() throws {
        let opened = Box<[URL]>([])
        let site = try #require(URL(string: "https://toji.or.jp/"))
        let maps = try #require(PlaceFacts.mapsURL(for: PlaceSample.place))
        let actions = PlaceActions(mapsURL: maps, website: site) { opened.value.append($0) }
        actions.openMaps()
        actions.openWebsite()
        PlaceActions(mapsURL: nil, website: nil) { opened.value.append($0) }.openWebsite()
        #expect(opened.value == [maps, site])
    }

    @Test func pickingAResultRemembersTheSearchAndOpensIt() {
        let model = SearchModel()
        model.pick("kyoto")
        #expect(model.text == "kyoto")
        let recents = RecentSearchStore(defaults: Fresh.defaults())
        let router = Router()
        let opener = SearchOpener(model: model, recents: recents, router: router)
        opener.open(SearchResult(station: PreviewData.kyotoSummary))
        #expect(router.path == [.station("Q801046")])
        #expect(recents.items == ["kyoto"])
        opener.open(SearchResult.kyoStations[0])
        #expect(router.path == [.station("Q801046")])
    }

    @Test func retryingTheLaunchOpensTheDataAgain() async throws {
        let opens = Box(0)
        let model = AppModel(
            options: LaunchOptions(arguments: ["-skipSplash"]),
            settings: AppSettings(defaults: Fresh.defaults()),
            photos: Fresh.photos()
        ) {
            opens.value += 1
            throw StationDatabaseError.open("missing")
        }
        await model.start()
        model.retry()
        try await Task.sleep(for: .milliseconds(300))
        #expect(opens.value == 2)
        #expect(model.phase == .failed)
    }

    @Test func stationEyebrowFallsBackFromCityToPrefectureToName() {
        let kyoto = StationSample.kyoto
        #expect(StationFacts.eyebrow(for: kyoto) == kyoto.summary.city)
        let noCity = Self.station(kyoto, city: nil, prefecture: kyoto.prefecture)
        #expect(StationFacts.eyebrow(for: noCity) == kyoto.prefecture)
        let bare = Self.station(kyoto, city: nil, prefecture: nil)
        #expect(StationFacts.eyebrow(for: bare) == kyoto.summary.name)
    }

    @Test func searchRowsNameWhatTheyAre() {
        let place = PlaceSearchHit(
            id: "P1", category: "temple", name: PreviewData.kyotoSummary.name, city: PreviewData.kyotoSummary.city)
        #expect(SearchResult(place: place).meta.english == "Temple · Shimogyō-ku, Kyoto")
        let summary = PreviewData.kyotoSummary
        let station = StationSummary(
            id: summary.id, name: summary.name, reading: nil, coordinate: summary.coordinate, city: nil)
        #expect(SearchResult(station: station).meta.english == "JR station")
        #expect(LineKind(data: "shinkansen") == .shinkansen)
        #expect(LineKind(data: "conventional") == .conventional)
    }

    @Test func previewDataFallsBackWhenNothingIsThere() throws {
        let bundle = try #require(Bundle(path: FileManager.default.temporaryDirectory.path))
        #expect(PreviewData.store(in: bundle) is MissingStore)
        #expect(PreviewData.library is StationLibrary)
        #expect(PreviewData.recentDefaults().stringArray(forKey: RecentSearchStore.key)?.count == 3)
    }

    @Test func photosLoadThroughTheLiveStore() async throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".jpg")
        try Data("photo".utf8).write(to: file)
        #expect(try await PhotoDownload.liveStore().data(for: file) == Data("photo".utf8))
        let plain = URLResponse(url: file, mimeType: nil, expectedContentLength: 5, textEncodingName: nil)
        try PhotoDownload.check(plain)
    }

    static func station(_ base: StationDetail, city: LocalizedText?, prefecture: LocalizedText?) -> StationDetail {
        let summary = base.summary
        return StationDetail(
            summary: StationSummary(
                id: summary.id, name: summary.name, reading: summary.reading, coordinate: summary.coordinate, city: city
            ),
            prefecture: prefecture,
            opened: nil,
            buildingYear: nil,
            about: nil,
            codes: [],
            operators: [],
            lines: [],
            otherLines: [],
            photos: []
        )
    }
}

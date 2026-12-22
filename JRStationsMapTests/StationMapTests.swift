import Foundation
import SwiftUI
import Testing

@testable import JRStationsMap

@MainActor
@Suite(.serialized)
struct StationMapTests {
    @Test func modelWithoutDataSaysSoAndIgnoresMoves() {
        let model = StationMapModel(database: nil)
        model.show(StationMapDefaults.start)
        #expect(model.status == .missing)
        #expect(model.stations.isEmpty)
    }

    @Test func bundledModelShowsTheStationsAroundKyoto() {
        let model = StationMapModel.bundled()
        #expect(model.status == .loading)
        model.show(StationMapDefaults.start)
        #expect(!model.stations.isEmpty)
        #expect(model.status == .stations(model.stations.count))
    }

    @Test func unreadableDataShowsAnError() throws {
        let model = StationMapModel(database: try StationDatabase(url: StationDatabaseTests.emptyFile()))
        model.show(StationMapDefaults.start)
        #expect(model.status == .unreadable)
        #expect(model.stations.isEmpty)
        #expect(model.lines.isEmpty)
    }

    @Test(arguments: [
        (0, MapStatus.empty),
        (1, MapStatus.stations(1)),
        (StationMapDefaults.limit, MapStatus.stations(StationMapDefaults.limit)),
        (StationMapDefaults.limit + 1, MapStatus.tooMany(StationMapDefaults.limit + 1)),
    ])
    func statusDescribesThePage(total: Int, status: MapStatus) {
        #expect(StationMapModel.describe(StationPage(total: total, stations: [])) == status)
    }

    @Test(arguments: [
        (MapStatus.missing, "駅のデータがありません", "The station data is missing"),
        (MapStatus.loading, "駅を読み込んでいます", "Loading stations"),
        (MapStatus.unreadable, "駅のデータを読み込めませんでした", "Could not read the station data"),
        (MapStatus.empty, "この範囲にJRの駅はありません", "No JR stations here"),
        (MapStatus.stations(1), "JRの駅 1件", "1 JR station"),
        (MapStatus.stations(42), "JRの駅 42件", "42 JR stations"),
        (MapStatus.tooMany(301), "拡大するとこの範囲のJRの駅301件を表示します", "Zoom in to see the 301 JR stations here"),
    ])
    func statusIsJapaneseWithAnEnglishTranslation(status: MapStatus, japanese: String, english: String) throws {
        #expect(try Self.read(status, "ja") == japanese)
        #expect(try Self.read(status, "en") == english)
    }

    static func map(_ model: StationMapModel, fix: UserFix) -> StationMapView {
        StationMapView(
            model: model, locator: MapLocator(), fix: fix, selectedID: nil, showsStations: true, onSelect: { _ in },
            onTap: { _ in }, onSettle: { _ in }
        )
    }

    static func read(_ status: MapStatus, _ language: String) throws -> String {
        String(localized: status.text, bundle: try AppStrings.bundle(language), locale: Locale(identifier: language))
    }

    @Test func aTapReachesTheNearestStationWithinAFingertip() throws {
        let model = StationMapModel.bundled()
        model.show(StationMapDefaults.start)
        let kyoto = try #require(model.stations.first { $0.id == "Q801046" })
        let dot = CGPoint(x: 200, y: 400)
        let project = { (place: Coordinate) -> CGPoint? in
            CGPoint(
                x: dot.x + (place.longitude - kyoto.longitude) * 3000,
                y: dot.y - (place.latitude - kyoto.latitude) * 3000)
        }
        #expect(model.station(at: dot, project: project) == "Q801046")
        #expect(model.station(at: CGPoint(x: 205, y: 404), project: project) == "Q801046")
        #expect(model.station(at: CGPoint(x: -4000, y: -4000), project: project) == nil)
        #expect(model.station(at: dot) { _ in nil } == nil)
    }

    @Test func hostedMapLoadsStationsWhenTheCameraSettles() async throws {
        let model = StationMapModel.bundled()
        let window = try Host.show(
            VStack {
                Self.map(model, fix: LocationFixtures.yurakucho)
                Self.map(model, fix: LocationFixtures.approximate)
            }
        )
        for _ in 0..<40 where model.status == .loading {
            try await Host.settle()
        }
        try await Host.settle()
        #expect(model.status == .stations(model.stations.count))
        #expect(!model.stations.isEmpty)
        window.isHidden = true
    }
}

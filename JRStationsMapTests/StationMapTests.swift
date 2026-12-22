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
            model: model, locator: MapLocator(), fix: fix, selected: SelectedStation(StationSample.kyoto),
            showsStations: true,
            places: MapPlacePins(places: MapPlaceSample.all, selectedID: MapPlaceSample.toji.id) { _ in },
            onSelect: { _ in }, onTap: { _ in }, onSettle: { _, _ in }, onMove: {}
        )
    }

    static func read(_ status: MapStatus, _ language: String) throws -> String {
        String(localized: status.text, bundle: try AppStrings.bundle(language), locale: Locale(identifier: language))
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

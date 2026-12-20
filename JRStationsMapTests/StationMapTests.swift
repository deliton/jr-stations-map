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
        (MapStatus.missing, LocalizedStringKey("駅のデータがありません")),
        (MapStatus.loading, LocalizedStringKey("駅を読み込んでいます")),
        (MapStatus.unreadable, LocalizedStringKey("駅のデータを読み込めませんでした")),
        (MapStatus.empty, LocalizedStringKey("この範囲にJRの駅はありません")),
        (MapStatus.stations(42), LocalizedStringKey("JRの駅 \(42)件")),
        (MapStatus.tooMany(301), LocalizedStringKey("拡大するとこの範囲のJRの駅\(301)件を表示します")),
    ])
    func statusIsWrittenInJapanese(status: MapStatus, key: LocalizedStringKey) {
        #expect(status.text == key)
    }

    @Test(arguments: [
        ("駅のデータがありません", "The station data is missing"),
        ("駅を読み込んでいます", "Loading stations"),
        ("駅のデータを読み込めませんでした", "Could not read the station data"),
        ("この範囲にJRの駅はありません", "No JR stations here"),
    ])
    func statusIsTranslatedToEnglish(japanese: String, english: String) throws {
        #expect(try AppStrings.format(japanese, language: "en") == english)
        #expect(try AppStrings.format(japanese, language: "ja") == japanese)
    }

    @Test(arguments: [
        (1, "JRの駅 1件", "1 JR station"),
        (42, "JRの駅 42件", "42 JR stations"),
    ])
    func stationCountIsPluralInEnglish(count: Int, japanese: String, english: String) throws {
        #expect(try AppStrings.format("JRの駅 %lld件", language: "en", count) == english)
        #expect(try AppStrings.format("JRの駅 %lld件", language: "ja", count) == japanese)
    }

    @Test func crowdedAreaAsksToZoomIn() throws {
        let key = "拡大するとこの範囲のJRの駅%lld件を表示します"
        #expect(try AppStrings.format(key, language: "en", 301) == "Zoom in to see the 301 JR stations here")
        #expect(try AppStrings.format(key, language: "ja", 301) == "拡大するとこの範囲のJRの駅301件を表示します")
    }

    @Test func hostedMapLoadsStationsWhenTheCameraSettles() async throws {
        let model = StationMapModel.bundled()
        let window = try Host.show(StationMapView(model: model))
        for _ in 0..<40 where model.status == .loading {
            try await Host.settle()
        }
        try await Host.settle()
        #expect(model.status == .stations(model.stations.count))
        #expect(!model.stations.isEmpty)
        window.isHidden = true
    }
}

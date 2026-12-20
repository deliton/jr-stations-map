import Foundation
import Testing

@testable import JRStationsMap

@MainActor
@Suite(.serialized)
struct StationMapTests {
    @Test func modelWithoutDataSaysSoAndIgnoresMoves() {
        let model = StationMapModel(database: nil)
        model.show(StationMapDefaults.start)
        #expect(model.status == "The station data is missing")
        #expect(model.stations.isEmpty)
    }

    @Test func bundledModelShowsTheStationsAroundKyoto() {
        let model = StationMapModel.bundled()
        #expect(model.status == "Loading stations")
        model.show(StationMapDefaults.start)
        #expect(!model.stations.isEmpty)
        #expect(model.status == "\(model.stations.count) JR stations")
    }

    @Test func unreadableDataShowsAnError() throws {
        let model = StationMapModel(database: try StationDatabase(url: StationDatabaseTests.emptyFile()))
        model.show(StationMapDefaults.start)
        #expect(model.status == "Could not read the station data")
        #expect(model.stations.isEmpty)
        #expect(model.lines.isEmpty)
    }

    @Test(arguments: [
        (0, "No JR stations here"),
        (1, "1 JR station"),
        (StationMapDefaults.limit, "\(StationMapDefaults.limit) JR stations"),
        (StationMapDefaults.limit + 1, "Zoom in to see the \(StationMapDefaults.limit + 1) JR stations here"),
    ])
    func statusDescribesThePage(total: Int, text: String) {
        #expect(StationMapModel.describe(StationPage(total: total, stations: [])) == text)
    }

    @Test func hostedMapLoadsStationsWhenTheCameraSettles() async throws {
        let model = StationMapModel.bundled()
        let window = try Host.show(StationMapView(model: model))
        for _ in 0..<40 where model.status == "Loading stations" {
            try await Host.settle()
        }
        try await Host.settle()
        #expect(model.status.hasSuffix("JR stations"))
        #expect(!model.stations.isEmpty)
        window.isHidden = true
    }
}

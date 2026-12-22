import XCTest

@testable import JRStationsMap

final class MapPlacesPerformanceTests: XCTestCase {
    @MainActor
    func testChoosingPinsForCentralTokyo() async throws {
        let area = MapPlacesTests.area(latitude: 35.68, longitude: 139.76, span: 0.14)
        let project = MapPlacesTests.projection(area)
        let stations = try MapPlacesTests.stations(in: area)
        let model = MapPlacesModel(store: try StationLibrary.bundled())
        await model.show(area, around: stations, project: project)
        XCTAssertGreaterThan(stations.count, 30)
        XCTAssertFalse(model.pins.isEmpty)
        measure(metrics: [XCTClockMetric(), XCTCPUMetric()]) {
            model.arrange(around: stations, project: project)
        }
    }

    @MainActor
    func testLoadingThePlacesOfCentralTokyo() async throws {
        let library = try StationLibrary.bundled()
        let area = MapPlacesTests.area(latitude: 35.68, longitude: 139.76, span: 0.5)
        let clock = ContinuousClock()
        var slowest = Duration.zero
        for _ in 0..<10 {
            let time = try await clock.measure {
                let history = try await library.mapPlaces(.history, in: area, limit: MapPlacesModel.candidates)
                XCTAssertEqual(history.count, MapPlacesModel.candidates)
                _ = try await library.mapPlaces(.sights, in: area, limit: MapPlacesModel.candidates)
            }
            slowest = max(slowest, time)
        }
        print("slowest load of the places of central Tokyo: \(slowest)")
        XCTAssertLessThan(slowest, .milliseconds(250))
    }
}

import XCTest

@testable import JRStationsMap

final class MapPlacesPerformanceTests: XCTestCase {
    @MainActor
    func testChoosingPinsForCentralTokyo() async throws {
        let area = MapPlacesTests.area(latitude: 35.68, longitude: 139.76, span: 0.14)
        let project = MapPlacesTests.projection(area)
        let stations = try MapPlacesTests.stations(in: area)
        let model = MapPlacesModel(store: try StationLibrary.bundled())
        await model.show(area, around: { stations }, project: project)
        XCTAssertGreaterThan(stations.count, 30)
        XCTAssertFalse(model.pins.isEmpty)
        measure(metrics: [XCTClockMetric(), XCTCPUMetric()]) {
            model.arrange(around: stations, project: project)
        }
    }

    func testLoadingThePlacesOfCentralTokyo() async throws {
        let area = await MapPlacesTests.area(latitude: 35.68, longitude: 139.76, span: 0.5)
        let limit = MapPlacesModel.candidates
        var readings: [Duration] = []
        for _ in 0..<10 {
            readings.append(try await StationLibrary.bundled().timeToLoadPlaces(in: area, limit: limit))
        }
        print("loads of the places of central Tokyo: \(readings)")
        XCTAssertLessThan(try XCTUnwrap(readings.max()), .milliseconds(250))
    }
}

extension StationLibrary {
    func timeToLoadPlaces(in area: StationArea, limit: Int) throws -> Duration {
        try ContinuousClock().measure {
            let history = try mapPlaces(.history, in: area, limit: limit)
            XCTAssertEqual(history.count, limit)
            _ = try mapPlaces(.sights, in: area, limit: limit)
        }
    }
}

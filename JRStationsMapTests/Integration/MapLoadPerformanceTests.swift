import MapKit
import XCTest

@testable import JRStationsMap

final class MapLoadPerformanceTests: XCTestCase {
    static func region(latitude: Double, longitude: Double, span: Double) -> MKCoordinateRegion {
        MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: latitude, longitude: longitude),
            span: MKCoordinateSpan(latitudeDelta: span, longitudeDelta: span)
        )
    }

    static let tokyo = region(latitude: 35.68, longitude: 139.76, span: 0.5)
    static let japan = region(latitude: 36, longitude: 137, span: 22)

    @MainActor
    func measureShowing(_ region: MKCoordinateRegion) -> StationMapModel {
        let model = StationMapModel.bundled()
        model.show(region)
        measure(metrics: [XCTClockMetric(), XCTCPUMetric(), XCTMemoryMetric()]) {
            model.show(region)
        }
        return model
    }

    @MainActor
    func testShowingCentralTokyo() {
        let model = measureShowing(Self.tokyo)
        XCTAssertGreaterThan(model.stations.count, 150)
        XCTAssertLessThanOrEqual(model.stations.count, StationMapDefaults.limit)
    }

    @MainActor
    func testShowingAllOfJapan() {
        let model = measureShowing(Self.japan)
        guard case .tooMany(let total) = model.status else {
            return XCTFail("all of Japan shows \(model.status)")
        }
        XCTAssertGreaterThan(total, 4000)
        XCTAssertTrue(model.stations.isEmpty)
        XCTAssertGreaterThan(model.lines.count, 500)
    }

    @MainActor
    func testLoadingTheMapTheFirstTime() {
        measure(metrics: [XCTClockMetric(), XCTMemoryMetric()]) {
            let model = StationMapModel.bundled()
            model.show(Self.japan)
            model.show(Self.tokyo)
            XCTAssertFalse(model.lines.isEmpty)
        }
    }
}

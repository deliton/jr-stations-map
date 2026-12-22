import Foundation
import MapKit
import SwiftUI
import Testing

@testable import JRStationsMap

@MainActor
struct LineShapeTests {
    @Test func decodesTheReferencePolyline() {
        let points = EncodedPolyline.decode("_p~iF~ps|U_ulLnnqC_mqNvxq`@")
        #expect(points.count == 3)
        #expect(abs(points[0].latitude - 38.5) < 1e-9)
        #expect(abs(points[0].longitude + 120.2) < 1e-9)
        #expect(abs(points[2].latitude - 43.252) < 1e-9)
        #expect(abs(points[2].longitude + 126.453) < 1e-9)
    }

    @Test func aCutOffPolylineStopsAtTheLastWholePoint() {
        #expect(EncodedPolyline.decode("_p~iF~ps|U_ulL").count == 1)
        #expect(EncodedPolyline.decode("").isEmpty)
    }

    @Test func lineColoursComeFromTheHexValue() {
        #expect(LineColor.color("0072BC") == Color(red: 0, green: 114.0 / 255, blue: 188.0 / 255))
        #expect(LineColor.color(nil) == LineColor.fallback)
        #expect(LineColor.color("0072B") == LineColor.fallback)
        #expect(LineColor.color("GGGGGG") == LineColor.fallback)
    }

    @Test func aPathKnowsWhetherItCrossesAnArea() {
        let coordinates = [
            CLLocationCoordinate2D(latitude: 34.9, longitude: 135.7),
            CLLocationCoordinate2D(latitude: 35.0, longitude: 135.8),
        ]
        let path = LinePath(id: "a 0", lineID: "a", color: .blue, coordinates: coordinates)
        #expect(path.meets(StationArea(region: StationMapDefaults.start)))
        #expect(!path.meets(StationArea(region: StationDatabaseTests.japanEast)))
        let empty = LinePath(id: "b 0", lineID: "b", color: .blue, coordinates: [])
        #expect(empty.north == 0 && empty.east == 0)
    }

    @Test func detailFollowsTheZoom() {
        #expect(LineDetail.fitting(StationMapDefaults.start) == .close)
        #expect(LineDetail.fitting(StationDatabaseTests.japan) == .overview)
        #expect(LineDetail.overview.zoom == 0)
        #expect(LineDetail.close.zoom == 10)
    }

    @Test func bundledDatabaseHasColouredShapesAtBothDetails() throws {
        let database = try StationDatabase.bundled()
        let start = ContinuousClock.now
        let close = try database.linePaths(.close)
        let overview = try database.linePaths(.overview)
        let elapsed = ContinuousClock.now - start
        let points = close.reduce(0) { $0 + $1.coordinates.count } + overview.reduce(0) { $0 + $1.coordinates.count }
        print("line shapes: \(close.count) close and \(overview.count) overview paths, \(points) points, \(elapsed)")
        #expect(close.contains { $0.lineID == "Q1195820-jr-west" && $0.color == LineColor.color("0072BC") })
        #expect(close.contains { $0.color == LineColor.fallback })
        #expect(overview.count > 100)
        #expect(elapsed < .seconds(2))
    }

    @Test func modelShowsOnlyTheLinesInView() {
        let model = StationMapModel.bundled()
        model.show(StationMapDefaults.start)
        let area = StationArea(region: StationMapDefaults.start)
        #expect(!model.lines.isEmpty)
        #expect(model.lines.allSatisfy { $0.meets(area) })
        #expect(model.lines.contains { $0.lineID == "Q1195820-jr-west" })
        let near = Set(model.lines.map(\.id))
        let shown = model.lines.count
        model.show(StationMapDefaults.start)
        #expect(model.lines.count == shown)
        model.show(StationDatabaseTests.japan)
        #expect(model.lines.count > shown)
        #expect(near.isDisjoint(with: model.lines.map(\.id)))
    }
}

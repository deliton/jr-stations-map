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
        #expect(LineDetail.fitting(StationMapDefaults.start) == .near)
        #expect(LineDetail.fitting(StationMapTests.region(span: 0.5)) == .close)
        #expect(LineDetail.fitting(StationDatabaseTests.japan) == .overview)
        #expect(LineDetail.overview.level < LineDetail.close.level)
        #expect(LineDetail.close.level < LineDetail.near.level)
    }

    @Test func bundledDatabaseHasColouredTracksAtEveryDetail() throws {
        let database = try StationDatabase.bundled()
        let japan = StationArea(region: StationDatabaseTests.japan)
        let start = ContinuousClock.now
        let near = try database.linePaths(.near, in: japan)
        let close = try database.linePaths(.close, in: japan)
        let overview = try database.linePaths(.overview, in: japan)
        let elapsed = ContinuousClock.now - start
        let points = [near, close, overview].map { paths in paths.reduce(0) { $0 + $1.coordinates.count } }
        print("line tracks: \(near.count) near, \(close.count) close, \(overview.count) overview, \(points), \(elapsed)")
        for paths in [near, close, overview] {
            #expect(paths.contains { $0.lineID == "Q1195820-jr-west" && $0.color == LineColor.color("0072BC") })
            #expect(Set(paths.map(\.lineID)) == Set(near.map(\.lineID)))
        }
        #expect(points[0] > points[1] && points[1] > points[2])
        #expect(near.contains { !$0.lanes.isEmpty })
        #expect(close.allSatisfy(\.lanes.isEmpty))
        #expect(elapsed < .seconds(2))
    }

    @Test func nearTracksAreReadOnlyAroundTheScreen() throws {
        let database = try StationDatabase.bundled()
        let area = StationArea(region: StationMapDefaults.start)
        let shown = try database.linePaths(.near, in: area)
        let all = try database.linePaths(.near, in: StationArea(region: StationDatabaseTests.japan))
        #expect(!shown.isEmpty)
        #expect(shown.count * 20 < all.count)
        #expect(shown.allSatisfy { $0.meets(area) })
        let first = try #require(shown.first)
        let marked = LinePath(id: first.id, lineID: "kept", color: .red, coordinates: [])
        #expect(try database.linePaths(.near, in: area, known: [first.id: marked]).first?.lineID == "kept")
    }

    @Test func modelShowsOnlyTheLinesInView() {
        let model = StationMapModel.bundled()
        model.show(StationMapDefaults.start)
        let area = StationArea(region: StationMapDefaults.start).widened(by: 2 * StationMapDefaults.margin)
        #expect(!model.lines.isEmpty)
        #expect(model.lines.allSatisfy { $0.meets(area) })
        #expect(model.lines.contains { $0.lineID == "Q1195820-jr-west" })
        let near = Set(model.lines.map(\.id))
        model.show(StationMapDefaults.start)
        #expect(Set(model.lines.map(\.id)) == near)
        model.show(StationMapTests.region(span: 0.5))
        let close = Set(model.lines.map(\.id))
        #expect(near.isDisjoint(with: close))
        model.show(StationDatabaseTests.japan)
        #expect(model.lines.count > close.count)
        #expect(close.isDisjoint(with: model.lines.map(\.id)))
    }

    @Test func linesOnOneTrackMoveApartAgainAfterAZoom() throws {
        let model = StationMapModel.bundled()
        let tokyo = CLLocationCoordinate2D(latitude: 35.6868, longitude: 139.7699)
        let wide = MKCoordinateSpan(latitudeDelta: 0.04, longitudeDelta: 0.04)
        let tight = MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
        model.show(MKCoordinateRegion(center: tokyo, span: wide))
        let before = Set(model.lines.map(\.id))
        model.show(MKCoordinateRegion(center: tokyo, span: tight))
        let after = Set(model.lines.map(\.id))
        #expect(!after.isSubset(of: before))
        #expect(!after.isDisjoint(with: before))
    }
}

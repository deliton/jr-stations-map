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
        print("line tracks: \([near, close, overview].map(\.count)) paths, \(points) points, \(elapsed)")
        for paths in [near, close, overview] {
            #expect(paths.contains { $0.lineID == "Q1195820-jr-west" && $0.color == LineColor.color("0072BC") })
            #expect(Set(paths.map(\.lineID)) == Set(near.map(\.lineID)))
        }
        #expect(points[0] > points[1] && points[1] > points[2])
        #expect(near.contains { !$0.lanes.isEmpty })
        #expect(near.contains { $0.color == LineColor.fallback })
        #expect(close.allSatisfy { $0.lanes.isEmpty })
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

    @Test func lanesFollowTheFingersDuringAPinch() {
        let tokyo = CLLocationCoordinate2D(latitude: 35.6868, longitude: 139.7699)
        let region = { (span: Double) in
            MKCoordinateRegion(center: tokyo, span: MKCoordinateSpan(latitudeDelta: span, longitudeDelta: span))
        }
        let pinched = StationMapModel.bundled()
        pinched.show(region(0.04))
        let wide = Set(pinched.lines.map(\.id))
        pinched.follow(region(0.041))
        #expect(Set(pinched.lines.map(\.id)) == wide)
        pinched.follow(region(0.01))
        let settled = StationMapModel.bundled()
        settled.show(region(0.01))
        #expect(Set(settled.lines.map(\.id)).isSubset(of: Set(pinched.lines.map(\.id))))
        #expect(!Set(settled.lines.map(\.id)).isSubset(of: wide))
    }

    @Test func aTurnedMapKeepsTheLanesOfItsRealScale() {
        let tokyo = CLLocationCoordinate2D(latitude: 35.6868, longitude: 139.7699)
        let region = { (span: Double) in
            MKCoordinateRegion(center: tokyo, span: MKCoordinateSpan(latitudeDelta: span, longitudeDelta: span))
        }
        let model = StationMapModel.bundled()
        model.show(region(0.04))
        let level = Set(model.lines.map(\.id))
        let scale = StationDensity.scale(of: region(0.04), width: StationMapDefaults.size.width)
        model.show(region(0.08), scale: scale)
        #expect(level.isSubset(of: Set(model.lines.map(\.id))))
        model.show(region(0.08))
        #expect(!level.isSubset(of: Set(model.lines.map(\.id))))
    }
}

extension LinePath {
    func meets(_ area: StationArea) -> Bool {
        let latitudes = coordinates.map(\.latitude)
        let longitudes = coordinates.map(\.longitude)
        guard let south = latitudes.min(), let north = latitudes.max() else { return false }
        guard let west = longitudes.min(), let east = longitudes.max() else { return false }
        return south <= area.north && north >= area.south && west <= area.east && east >= area.west
    }
}

import Foundation
import MapKit
import SwiftUI
import Testing

@testable import JRStationsMap

struct StationDatabaseTests {
    static let japan = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 36, longitude: 137),
        span: MKCoordinateSpan(latitudeDelta: 22, longitudeDelta: 24)
    )

    static let japanEast = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 43, longitude: 141.3),
        span: MKCoordinateSpan(latitudeDelta: 0.1, longitudeDelta: 0.1)
    )

    static func emptyFile() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".sqlite")
        try Data().write(to: url)
        return url
    }

    @Test func bundledDatabaseListsTheStationsAroundKyoto() throws {
        let database = try StationDatabase.bundled()
        let area = StationArea(region: StationMapDefaults.start)
        let stations = try database.stations(language: .japanese)
        let around = stations.filter { area.contains($0.place) }
        #expect(stations.count > 4000)
        #expect(around.count > 10)
        #expect(around.first?.title == "京都駅")
    }

    @Test func englishTitlesAreTheTranslation() throws {
        let stations = try StationDatabase.bundled().stations(language: .english)
        #expect(stations.contains { $0.title == "Kyōto Station" })
    }

    @Test func japaneseOnlyForJapanesePhones() {
        #expect(StationLanguage.preferred(["ja-JP", "en-US"]) == .japanese)
        #expect(StationLanguage.preferred(["en-GB", "ja-JP"]) == .english)
        #expect(StationLanguage.preferred(["pt-BR", "en-US"]) == .english)
        #expect(StationLanguage.preferred(["pt-BR", "ja-JP"]) == .japanese)
        #expect(StationLanguage.preferred(["pt-BR"]) == .english)
        #expect(StationLanguage.preferred([]) == .english)
    }

    @Test func theBusiestInterchangeComesFirstAndIsNeverHidden() throws {
        let stations = try StationDatabase.bundled().stations(language: .japanese)
        let first = try #require(stations.first)
        #expect(first.title == "東京駅")
        #expect(first.clearance == .infinity)
        #expect(stations.dropFirst().allSatisfy { $0.clearance < .infinity })
    }

    @Test(arguments: [
        ("Q800953", ["FFD700"]),
        ("Q375154", ["9ACD32"]),
        ("Q80562", ["00BFFF", "F68B1E", "FFD400"]),
        ("Q801046", ["0000CD", "0072BC", "878DDC", "B67C2B"]),
    ])
    func aStationCarriesTheColoursOfItsLines(id: String, colors: [String]) throws {
        let station = try #require(try StationDatabase.bundled().stations().first { $0.id == id })
        #expect(station.lineColors == colors)
        #expect(station.pinColor == (colors.count == 1 ? LineColor.color(colors[0]) : StationDot.interchange))
    }

    @Test(arguments: ["Q848232", "Q871547"])
    func aStationOfTwoLinesInOneColourIsStillAnInterchange(id: String) throws {
        let station = try #require(try StationDatabase.bundled().stations().first { $0.id == id })
        #expect(station.lineColors.count == 1)
        #expect(station.lineCount == 2)
        #expect(station.pinColor == StationDot.interchange)
    }

    @Test func aLineSplitBetweenTwoCompaniesIsOneLine() throws {
        let station = try #require(try StationDatabase.bundled().stations().first { $0.id == "Q15629351" })
        #expect(station.lineCount == 1)
        #expect(station.pinColor == Color(.shinkansenBeam))
    }

    @Test func theStopsOfTheShinkansenAreMarked() throws {
        let stations = try StationDatabase.bundled().stations()
        let stops = stations.filter(\.isShinkansenStop)
        #expect(stops.count > 90 && stops.count < 120)
        #expect(stops.contains { $0.id == "Q801046" })
        #expect(!stops.contains { $0.id == "Q800953" })
        #expect(stops.allSatisfy { $0.tagClearance > 0 })
        #expect(stations.allSatisfy { $0.isShinkansenStop || $0.tagClearance == 0 })
    }

    @Test func aStationWithoutAColourUsesTheFallback() {
        #expect(StationRecord(id: "a", title: "A", latitude: 35, longitude: 135).pinColor == LineColor.fallback)
    }

    @Test func everyPinStandsOnATrack() throws {
        let database = try StationDatabase.bundled()
        let area = StationArea(region: StationMapTests.region(span: 0.1))
        let tracks = try database.linePaths(.near, in: area.widened(by: 1)).map { path in
            path.coordinates.map { Coordinate(latitude: $0.latitude, longitude: $0.longitude) }
        }
        let single = try database.stations().filter { area.contains($0.place) && $0.lineColors.count == 1 }
        #expect(single.count > 5)
        for station in single {
            let away = tracks.map { TraceGeometry.project(station.place, on: $0).distance }.min() ?? .infinity
            #expect(away < 15, "\(station.title) is \(away) m from its track")
        }
    }

    @Test func areaSpansTheRegion() {
        let area = StationArea(region: StationMapDefaults.start)
        #expect(abs(area.north - area.south - StationMapDefaults.start.span.latitudeDelta) < 1e-9)
        #expect(abs(area.east - area.west - StationMapDefaults.start.span.longitudeDelta) < 1e-9)
    }

    @Test func missingFileFailsToOpen() {
        let url = URL(fileURLWithPath: "/nonexistent/jr-stations.sqlite")
        #expect(throws: StationDatabaseError.open("unable to open database file")) {
            try StationDatabase(url: url)
        }
    }

    @Test func bundleWithoutTheDatabaseFails() throws {
        let bundle = try #require(Bundle(path: FileManager.default.temporaryDirectory.path))
        #expect(throws: StationDatabaseError.open("jr-stations.sqlite is not in the app bundle")) {
            try StationDatabase.bundled(in: bundle)
        }
    }

    @Test func databaseWithoutTablesFailsToQuery() throws {
        let database = try StationDatabase(url: Self.emptyFile())
        #expect(throws: StationDatabaseError.query("no such table: station")) {
            try database.stations()
        }
    }
}

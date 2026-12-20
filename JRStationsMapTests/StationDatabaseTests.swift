import Foundation
import MapKit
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
        let page = try database.stations(in: area, limit: StationMapDefaults.limit, language: .japanese)
        #expect(page.total == page.stations.count)
        #expect(page.stations.contains { $0.title == "京都駅" })
        let first = try #require(page.stations.first)
        #expect(abs(first.coordinate.latitude - StationMapDefaults.start.center.latitude) < 0.07)
    }

    @Test func englishTitlesAreTheTranslation() throws {
        let database = try StationDatabase.bundled()
        let area = StationArea(region: StationMapDefaults.start)
        let page = try database.stations(in: area, limit: StationMapDefaults.limit, language: .english)
        #expect(page.stations.contains { $0.title == "Kyōto Station" })
    }

    @Test func japaneseOnlyForJapanesePhones() {
        #expect(StationLanguage.preferred(["ja-JP", "en-US"]) == .japanese)
        #expect(StationLanguage.preferred(["en-GB", "ja-JP"]) == .english)
        #expect(StationLanguage.preferred(["pt-BR", "en-US"]) == .english)
        #expect(StationLanguage.preferred(["pt-BR", "ja-JP"]) == .japanese)
        #expect(StationLanguage.preferred(["pt-BR"]) == .english)
        #expect(StationLanguage.preferred([]) == .english)
    }

    @Test func aCrowdedAreaReturnsOnlyTheCount() throws {
        let database = try StationDatabase.bundled()
        let page = try database.stations(in: StationArea(region: Self.japan), limit: StationMapDefaults.limit)
        #expect(page.total > StationMapDefaults.limit)
        #expect(page.stations.isEmpty)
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
            try database.stations(in: StationArea(region: StationMapDefaults.start), limit: 1)
        }
    }

    @Test func nullTextReadsAsEmpty() throws {
        let database = try StationDatabase(url: Self.emptyFile())
        let values = try database.rows("SELECT NULL UNION ALL SELECT 'Kyoto'", []) { StationDatabase.text($0, 0) }
        #expect(values == ["", "Kyoto"])
    }

    @Test func errorWhileSteppingFailsTheQuery() throws {
        let database = try StationDatabase(url: Self.emptyFile())
        #expect(throws: StationDatabaseError.query("integer overflow")) {
            try database.rows("SELECT abs(-9223372036854775807 - 1)", []) { _ in 0 }
        }
    }
}

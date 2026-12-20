import Foundation
import MapKit
import SQLite3

struct StationRecord: Identifiable {
    let id: String
    let title: String
    let latitude: Double
    let longitude: Double

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

struct StationArea {
    let south: Double
    let north: Double
    let west: Double
    let east: Double

    init(region: MKCoordinateRegion) {
        south = region.center.latitude - region.span.latitudeDelta / 2
        north = region.center.latitude + region.span.latitudeDelta / 2
        west = region.center.longitude - region.span.longitudeDelta / 2
        east = region.center.longitude + region.span.longitudeDelta / 2
    }
}

struct ShapeRow {
    let lineID: String
    let hex: String?
    let polylines: String
}

struct StationPage {
    let total: Int
    let stations: [StationRecord]
}

enum StationLanguage: Equatable {
    case japanese
    case english

    static func preferred(_ languages: [String] = Locale.preferredLanguages) -> StationLanguage {
        let supported = languages.first { $0.hasPrefix("ja") || $0.hasPrefix("en") }
        return supported?.hasPrefix("en") == true ? .english : .japanese
    }

    var title: String {
        switch self {
        case .japanese: "COALESCE(name_ja, name_en, id)"
        case .english: "COALESCE(name_en, name_ja, id)"
        }
    }
}

enum StationDatabaseError: Error, Equatable {
    case open(String)
    case query(String)
}

final class StationDatabase {
    static let resourceName = "jr-stations"
    static let openStationsInArea = """
        FROM station WHERE status = 'open' AND parent_id IS NULL
        AND lat BETWEEN ?1 AND ?2 AND lon BETWEEN ?3 AND ?4
        """

    private let handle: OpaquePointer

    init(url: URL) throws {
        var pointer: OpaquePointer?
        let status = sqlite3_open_v2(url.path, &pointer, SQLITE_OPEN_READONLY, nil)
        guard status == SQLITE_OK, let pointer else {
            sqlite3_close(pointer)
            throw StationDatabaseError.open(String(cString: sqlite3_errstr(status)))
        }
        handle = pointer
    }

    deinit {
        sqlite3_close(handle)
    }

    static func bundled(in bundle: Bundle = .main) throws -> StationDatabase {
        guard let url = bundle.url(forResource: resourceName, withExtension: "sqlite") else {
            throw StationDatabaseError.open("\(resourceName).sqlite is not in the app bundle")
        }
        return try StationDatabase(url: url)
    }

    func stations(
        in area: StationArea,
        limit: Int,
        language: StationLanguage = .preferred()
    ) throws -> StationPage {
        let bounds = [area.south, area.north, area.west, area.east]
        let filter = Self.openStationsInArea
        let total = try rows("SELECT COUNT(*) " + filter, bounds) { Int(sqlite3_column_int64($0, 0)) }.reduce(0, +)
        guard total <= limit else { return StationPage(total: total, stations: []) }
        let sql = "SELECT id, \(language.title), lat, lon " + filter + " ORDER BY id"
        let stations = try rows(sql, bounds) { statement in
            StationRecord(
                id: Self.text(statement, 0),
                title: Self.text(statement, 1),
                latitude: sqlite3_column_double(statement, 2),
                longitude: sqlite3_column_double(statement, 3)
            )
        }
        return StationPage(total: total, stations: stations)
    }

    func linePaths(_ detail: LineDetail) throws -> [LinePath] {
        let sql = """
            SELECT line.id, line.color, line_shape.polyline FROM line_shape
            JOIN line ON line.id = line_shape.line_id WHERE line_shape.zoom = ?1
            ORDER BY line.name_kind, line.id
            """
        return try rows(sql, [detail.zoom]) { statement in
            ShapeRow(
                lineID: Self.text(statement, 0),
                hex: Self.optionalText(statement, 1),
                polylines: Self.text(statement, 2)
            )
        }
        .flatMap { row in
            row.polylines.split(separator: " ").enumerated().map { index, piece in
                LinePath(
                    id: "\(row.lineID) \(index)",
                    lineID: row.lineID,
                    color: LineColor.color(row.hex),
                    coordinates: EncodedPolyline.decode(String(piece))
                )
            }
        }
    }

    func rows<Row>(_ sql: String, _ values: [Double], row: (OpaquePointer) -> Row) throws -> [Row] {
        var pointer: OpaquePointer?
        guard sqlite3_prepare_v2(handle, sql, -1, &pointer, nil) == SQLITE_OK, let statement = pointer else {
            throw StationDatabaseError.query(String(cString: sqlite3_errmsg(handle)))
        }
        defer { sqlite3_finalize(statement) }
        for (index, value) in values.enumerated() {
            sqlite3_bind_double(statement, Int32(index + 1), value)
        }
        var result: [Row] = []
        var status = sqlite3_step(statement)
        while status == SQLITE_ROW {
            result.append(row(statement))
            status = sqlite3_step(statement)
        }
        guard status == SQLITE_DONE else {
            throw StationDatabaseError.query(String(cString: sqlite3_errmsg(handle)))
        }
        return result
    }

    static func optionalText(_ statement: OpaquePointer, _ column: Int32) -> String? {
        sqlite3_column_text(statement, column).map { String(cString: $0) }
    }

    static func text(_ statement: OpaquePointer, _ column: Int32) -> String {
        sqlite3_column_text(statement, column).map { String(cString: $0) } ?? ""
    }
}

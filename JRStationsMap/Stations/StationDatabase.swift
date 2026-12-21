import Foundation
import MapKit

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

    func contains(_ point: Coordinate) -> Bool {
        (south...north).contains(point.latitude) && (west...east).contains(point.longitude)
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
        return supported?.hasPrefix("ja") == true ? .japanese : .english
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

    private let connection: SQLiteConnection

    init(url: URL) throws {
        connection = try SQLiteConnection(url: url)
    }

    static func bundledURL(in bundle: Bundle = .main) throws -> URL {
        guard let url = bundle.url(forResource: resourceName, withExtension: "sqlite") else {
            throw StationDatabaseError.open("\(resourceName).sqlite is not in the app bundle")
        }
        return url
    }

    static func bundled(in bundle: Bundle = .main) throws -> StationDatabase {
        try StationDatabase(url: bundledURL(in: bundle))
    }

    func stations(
        in area: StationArea,
        limit: Int,
        language: StationLanguage = .preferred()
    ) throws -> StationPage {
        let bounds = [area.south, area.north, area.west, area.east].map(SQLiteValue.real)
        let filter = Self.openStationsInArea
        let total = try connection.rows("SELECT COUNT(*) " + filter, bounds) { $0.integer(0) }.reduce(0, +)
        guard total <= limit else { return StationPage(total: total, stations: []) }
        let sql = "SELECT id, \(language.title), lat, lon " + filter + " ORDER BY id"
        let stations = try connection.rows(sql, bounds) { row in
            StationRecord(id: row.text(0), title: row.text(1), latitude: row.real(2), longitude: row.real(3))
        }
        return StationPage(total: total, stations: stations)
    }

    func linePaths(_ detail: LineDetail) throws -> [LinePath] {
        let sql = """
            SELECT line.id, line.color, line_shape.polyline FROM line_shape
            JOIN line ON line.id = line_shape.line_id WHERE line_shape.zoom = ?1
            ORDER BY line.name_kind, line.id
            """
        return try connection.rows(sql, [.real(detail.zoom)]) { row in
            ShapeRow(lineID: row.text(0), hex: row.optionalText(1), polylines: row.text(2))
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
}

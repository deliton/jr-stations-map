import Foundation
import MapKit
import SwiftUI

struct StationRecord: Identifiable {
    let id: String
    let title: String
    let latitude: Double
    let longitude: Double
    var lineColors: [String] = []
    var lineCount = 0
    var link: [CLLocationCoordinate2D] = []
    var clearance = Double.infinity
    var isShinkansenStop = false
    var tagClearance = 0.0

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    var place: Coordinate {
        Coordinate(latitude: latitude, longitude: longitude)
    }

    var pinColor: Color {
        guard lineCount <= 1 else { return StationDot.interchange }
        return isShinkansenStop ? Color(.shinkansenBeam) : LineColor.color(lineColors.first)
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

    init(south: Double, north: Double, west: Double, east: Double) {
        self.south = south
        self.north = north
        self.west = west
        self.east = east
    }

    func widened(by share: Double) -> StationArea {
        let height = (north - south) * share
        let width = (east - west) * share
        return StationArea(south: south - height, north: north + height, west: west - width, east: east + width)
    }

    func contains(_ point: Coordinate) -> Bool {
        (south...north).contains(point.latitude) && (west...east).contains(point.longitude)
    }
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

    func stations(language: StationLanguage = .preferred()) throws -> [StationRecord] {
        let sql = """
            WITH served AS (
                SELECT line_station.station_id AS station,
                MAX(COUNT(DISTINCT line.name_ja), COUNT(DISTINCT line.color)) AS lines,
                GROUP_CONCAT(DISTINCT line.color) AS colors,
                MAX(line.kind = 'shinkansen') AS express
                FROM line_station JOIN line ON line.id = line_station.line_id
                WHERE line_station.covered_by IS NULL OR line_station.covered_by = line_station.line_id
                GROUP BY line_station.station_id
            ), shared AS (
                SELECT station_id AS station, COUNT(*) AS others FROM station_other_line GROUP BY station_id
            )
            SELECT id, \(language.title), IFNULL(pin.lat, station.lat), IFNULL(pin.lon, station.lon),
            served.colors, IFNULL(served.lines, 0), pin.link, IFNULL(served.express, 0)
            FROM station LEFT JOIN served ON served.station = id LEFT JOIN shared ON shared.station = id
            LEFT JOIN station_pin pin ON pin.station_id = id
            WHERE status = 'open' AND parent_id IS NULL
            ORDER BY 6 DESC, IFNULL(shared.others, 0) DESC, id
            """
        let ranked = try connection.rows(sql) { row in
            StationRecord(
                id: row.text(0), title: row.text(1), latitude: row.real(2), longitude: row.real(3),
                lineColors: row.text(4).split(separator: ",").map(String.init).sorted(),
                lineCount: row.integer(5),
                link: EncodedPolyline.decode(row.text(6)),
                isShinkansenStop: row.integer(7) == 1
            )
        }
        return Self.spread(ranked)
    }

    private static func spread(_ ranked: [StationRecord]) -> [StationRecord] {
        let clearances = StationDensity.clearances(ranked.map(\.place))
        let stops = ranked.filter(\.isShinkansenStop)
        let spaces = StationDensity.clearances(stops.map(\.place))
        let tags = Dictionary(uniqueKeysWithValues: zip(stops.map(\.id), spaces))
        return zip(ranked, clearances).map { station, clearance in
            var placed = station
            placed.clearance = clearance
            placed.tagClearance = tags[station.id] ?? 0
            return placed
        }
    }

    func linePaths(
        _ detail: LineDetail, in area: StationArea, known: [String: LinePath] = [:]
    ) throws -> [LinePath] {
        let sql = """
            SELECT track.id, line.id, line.color, track.polyline, track.lanes, line.kind
            FROM line_track track JOIN line ON line.id = track.line_id
            WHERE track.level = ?1 AND track.south <= ?2 AND track.north >= ?3 AND track.west <= ?4 AND track.east >= ?5
            ORDER BY line.name_kind, line.id, track.id
            """
        let bounds = [area.north, area.south, area.east, area.west].map(SQLiteValue.real)
        return try connection.rows(sql, [.integer(detail.level)] + bounds) { row in
            let id = row.text(0)
            return known[id] ?? Self.path(row, id: id, wave: LineWave.fitting(detail))
        }
    }

    private static func path(_ row: SQLiteRow, id: String, wave: LineWave?) -> LinePath {
        let hex = row.optionalText(2)
        let track = EncodedPolyline.decode(row.text(3))
        let kind = LineKind(data: row.text(5))
        let tint = LineColor.tint(hex)
        return LinePath(
            id: id,
            lineID: row.text(1),
            color: kind == .shinkansen ? ShinkansenSilver.color : LineColor.color(hex),
            coordinates: track,
            lanes: LaneMark.parse(row.optionalText(4)),
            kind: kind,
            shades: wave?.stops(along: track, tone: kind == .shinkansen ? ShinkansenSilver.shade : tint.color) ?? []
        )
    }
}

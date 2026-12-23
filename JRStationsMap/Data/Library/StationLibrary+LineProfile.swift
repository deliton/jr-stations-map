import CoreGraphics
import Foundation

struct LineTraits {
    let summary: LineSummary
    let symbol: String?
    let isPopularName: Bool
}

struct NetworkShape: Sendable {
    let line: String
    let points: [Coordinate]
    let area: TraceArea
}

extension StationLibrary {
    static let traceZoom = 10
    static let overviewSpan = 2.0
    static let widestCard: CGFloat = 408
    static let cardMargin = 0.25

    func profile(of line: LineTraits, stops: [LineStop]) throws -> LineProfile {
        var profile = LineProfile(
            line: line.summary,
            stops: stops,
            symbol: line.symbol,
            isPopularName: line.isPopularName,
            sections: try sections(of: line.summary.id),
            covering: try lines(ids: Self.coveringIDs(stops)),
            branchNames: try branchNames(stops),
            shape: try shape(of: line.summary.id)
        )
        profile.trace = try trace(of: profile)
        profile.trace.nearby = try network(around: profile.trace, besides: line.summary.id)
        return profile
    }

    static func coveringIDs(_ stops: [LineStop]) -> [String] {
        var seen = Set<String>()
        return stops.compactMap(\.coveredBy).filter { seen.insert($0).inserted }
    }

    func lines(ids: [String]) throws -> [LineSummary] {
        guard !ids.isEmpty else { return [] }
        let sql = "SELECT \(Self.lineColumns) FROM \(Self.lineTables) WHERE l.id IN (\(Self.placeholders(ids.count)))"
        let found = try database.rows(sql, ids.map(SQLiteValue.text)) { Self.line($0, from: 0) }
        return ids.compactMap { id in found.first { $0.id == id } }
    }

    func sections(of id: String) throws -> [LineSection] {
        let sql = """
            SELECT sec.seq, f.name_ja, f.name_en, t.name_ja, t.name_en, \(Self.lineColumns)
            FROM line_section sec JOIN line l ON l.id = sec.official_line_id JOIN operator o ON o.id = l.operator_id
            JOIN station f ON f.id = sec.from_station_id JOIN station t ON t.id = sec.to_station_id
            WHERE sec.line_id = ?1 ORDER BY sec.seq
            """
        return try database.rows(sql, [.text(id)]) { row in
            LineSection(
                sequence: row.integer(0),
                line: Self.line(row, from: 5),
                start: LocalizedText(japanese: row.text(1), translation: row.optionalText(2)),
                end: LocalizedText(japanese: row.text(3), translation: row.optionalText(4))
            )
        }
    }

    func branchNames(_ stops: [LineStop]) throws -> [String: LocalizedText] {
        var junctionOf: [String: String] = [:]
        for stop in stops {
            guard let branch = stop.branch, !branch.hasPrefix("part-") else { continue }
            junctionOf[branch] = stop.leaves
        }
        let junctions = Set(junctionOf.values).sorted()
        guard !junctions.isEmpty else { return [:] }
        let sql = "SELECT id, name_ja, name_en FROM station WHERE id IN (\(Self.placeholders(junctions.count)))"
        let rows = try database.rows(sql, junctions.map(SQLiteValue.text)) { row in
            (row.text(0), LocalizedText(japanese: row.text(1), translation: row.optionalText(2)))
        }
        let names = Dictionary(uniqueKeysWithValues: rows)
        return junctionOf.compactMapValues { names[$0] }
    }

    func shape(of id: String) throws -> [String] {
        let sql = "SELECT polyline FROM line_shape WHERE line_id = ?1 ORDER BY zoom = ?2 DESC, zoom DESC LIMIT 1"
        return try database.rows(sql, [.text(id), .integer(Self.traceZoom)]) { $0.text(0) }
            .flatMap { $0.split(separator: " ").map(String.init) }
    }

    func trace(of profile: LineProfile) throws -> LineTrace {
        try LineTrace.plan(profile, own: TraceGeometry.pieces(profile.shape)) { start, end in
            try sharingLines(start.id, end.id, besides: profile.line.id).flatMap { line in
                try TraceGeometry.pieces(shape(of: line))
            }
        }
    }

    func network(around trace: LineTrace, besides line: String) throws -> [[Coordinate]] {
        guard let area = trace.area else { return [] }
        let visible = TraceFrame(area: area, width: Self.widestCard).visible.grown(by: Self.cardMargin)
        let zoom = max(area.spanX, area.spanY) > Self.overviewSpan ? 0 : Self.traceZoom
        return try shapes(zoom: zoom).filter { $0.line != line && $0.area.meets(visible) }.map(\.points)
    }

    func shapes(zoom: Int) throws -> [NetworkShape] {
        try cached(.network(zoom)) {
            let sql = "SELECT line_id, polyline FROM line_shape WHERE zoom = ?1 ORDER BY line_id"
            return try database.rows(sql, [.integer(zoom)]) { ($0.text(0), $0.text(1)) }.flatMap { line, encoded in
                TraceGeometry.pieces(encoded.split(separator: " ").map(String.init)).compactMap { points in
                    TraceArea(points).map { NetworkShape(line: line, points: points, area: $0) }
                }
            }
        }
    }

    func sharingLines(_ first: String, _ second: String, besides line: String) throws -> [String] {
        let sql = """
            SELECT DISTINCT x.line_id FROM line_station x JOIN station sx ON sx.id = x.station_id
            JOIN line_station y ON y.line_id = x.line_id JOIN station sy ON sy.id = y.station_id
            WHERE COALESCE(sx.parent_id, sx.id) = (SELECT COALESCE(parent_id, id) FROM station WHERE id = ?1)
            AND COALESCE(sy.parent_id, sy.id) = (SELECT COALESCE(parent_id, id) FROM station WHERE id = ?2)
            AND x.line_id <> ?3 ORDER BY x.line_id
            """
        return try database.rows(sql, [.text(first), .text(second), .text(line)]) { $0.text(0) }
    }
}

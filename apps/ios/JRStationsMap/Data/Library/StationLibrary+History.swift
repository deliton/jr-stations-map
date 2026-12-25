import Foundation

extension StationLibrary {
    func loadHistory(stationID: String) throws -> StationHistory {
        let events = try database.rows(
            "SELECT year, body_ja, body_en, source_id FROM station_event WHERE station_id = ?1 ORDER BY seq",
            [.text(stationID)],
            row: Self.event
        )
        let glossary = try database.rows(
            """
            SELECT term_ja, term_en, term_reading, body_ja, body_en FROM station_glossary_term
            WHERE station_id = ?1 ORDER BY seq
            """,
            [.text(stationID)]
        ) { row in
            GlossaryEntry(
                term: LocalizedText(japanese: row.text(0), translation: row.optionalText(1)),
                reading: row.optionalText(2),
                explanation: LocalizedText(japanese: row.text(3), translation: row.optionalText(4))
            )
        }
        return StationHistory(
            events: events,
            glossary: glossary,
            sources: try sources(owner: "station", id: stationID),
            town: try town(of: stationID),
            story: try story(of: stationID)
        )
    }

    func story(of stationID: String) throws -> StationStory? {
        let columns = try database.columns(of: "story")
        let parts = ["title", "intro", "today"].map { part in
            columns.contains("\(part)_ja") ? "\(part)_ja, \(part)_en" : "NULL, NULL"
        }
        let sql = "SELECT \(parts.joined(separator: ", ")) FROM story WHERE id = ?1"
        let found = try database.first(sql, [.text(stationID)]) { row in
            StationStory(
                title: .either(japanese: row.optionalText(0), english: row.optionalText(1)),
                intro: .either(japanese: row.optionalText(2), english: row.optionalText(3)),
                today: .either(japanese: row.optionalText(4), english: row.optionalText(5))
            )
        }
        return found.flatMap { $0 }
    }

    func highlights(of townID: String) throws -> [TownHighlight] {
        let titled = try database.columns(of: "town_highlight").contains("title_ja")
        let title = titled ? "title_ja, title_en" : "NULL, NULL"
        let sql = "SELECT body_ja, body_en, source_id, \(title) FROM town_highlight WHERE town_id = ?1 ORDER BY seq"
        return try database.rows(sql, [.text(townID)]) { row in
            TownHighlight(
                title: .either(japanese: row.optionalText(3), english: row.optionalText(4)),
                text: LocalizedText(japanese: row.text(0), translation: row.optionalText(1)),
                sourceID: row.text(2)
            )
        }
    }

    static func event(_ row: SQLiteRow) -> HistoryEvent {
        HistoryEvent(
            year: row.integer(0),
            text: LocalizedText(japanese: row.text(1), translation: row.optionalText(2)),
            sourceID: row.text(3)
        )
    }

    func town(of stationID: String) throws -> TownHistory? {
        let sql = """
            SELECT t.id, t.name_ja, t.name_en FROM station_town st JOIN town t ON t.id = st.town_id
            WHERE st.station_id = ?1
            """
        let found = try database.first(sql, [.text(stationID)]) { row in
            (id: row.text(0), name: LocalizedText(japanese: row.text(1), translation: row.optionalText(2)))
        }
        guard let found else { return nil }
        let events = try database.rows(
            "SELECT year, body_ja, body_en, source_id FROM town_event WHERE town_id = ?1 ORDER BY seq",
            [.text(found.id)],
            row: Self.event
        )
        return TownHistory(
            id: found.id,
            name: found.name,
            events: events,
            highlights: try highlights(of: found.id),
            sources: try sources(owner: "town", id: found.id)
        )
    }

    func sources(owner: String, id: String) throws -> [TextSource] {
        let sql = """
            SELECT ts.source_id, ts.title, ts.url, ts.history_url, ts.license, ts.license_url, n.body_ja, n.body_en
            FROM text_source ts JOIN text_notice n ON n.id = ts.notice_id
            WHERE ts.owner_type = ?1 AND ts.owner_id = ?2 ORDER BY ts.source_id
            """
        return try database.rows(sql, [.text(owner), .text(id)]) { row in
            TextSource(
                id: row.text(0),
                title: row.text(1),
                url: URL(string: row.text(2)),
                historyURL: URL(string: row.text(3)),
                license: row.text(4),
                licenseURL: URL(string: row.text(5)),
                notice: LocalizedText(japanese: row.text(6), translation: row.optionalText(7))
            )
        }
    }
}

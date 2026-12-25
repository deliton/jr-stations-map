import Foundation
import SQLite3

enum FixtureDatabase {
    static let rows = """
        INSERT INTO operator (id, qid, name_ja, name_en) VALUES ('jr-west', 'Q502125', '西日本旅客鉄道', 'JR West');
        INSERT INTO station (id, name_ja, name_en, name_kana, lat, lon, city_ja, city_en, building_year, status,
            source, license)
        VALUES ('S1', '東寺前駅', 'Tōjimae Station', 'とうじまええき', 34.98, 135.747, '京都市南区', 'Minami-ku, Kyoto',
            1997, 'open', 'test', 'CC0-1.0');
        INSERT INTO station (id, name_ja, name_en, name_kana, lat, lon, status, source, license)
        VALUES ('S2', '西大路駅', 'Nishiōji Station', 'にしおおじえき', 34.98, 135.731, 'open', 'test', 'CC0-1.0');
        INSERT INTO photo VALUES ('Broken.jpg', 'station', 'S1', 0, NULL, NULL, '', NULL, 1, 1, 'Someone', NULL,
            'CC0', NULL, 'https://commons.wikimedia.org/wiki/File:Broken.jpg', '2026-12-21');
        INSERT INTO station_other_line VALUES ('S1', '近畿日本鉄道', 'Kintetsu', '京都線', 'Kyoto Line');
        INSERT INTO place (id, category, name_ja, name_en, name_formal, city_ja, city_en, lat, lon, founded,
            height_m, heritage, summary_ja, summary_en, history_ja_md, history_en_md, hours_ja, hours_en,
            admission_ja, admission_en, notes_ja_md, notes_en_md, source, license)
        VALUES ('P1', 'temple', '東寺', 'Tō-ji', '教王護国寺', '京都市南区', 'Minami-ku, Kyoto', 34.980, 135.747, '796',
            54.8, 'world_heritage', '真言宗の寺。', 'A Shingon temple.', '796年に創建。', 'Founded in 796.',
            '8:00〜17:00', '8:00 to 17:00', '境内は無料', 'Grounds are free', '毎月21日は市', 'Market on the 21st',
            'test', 'CC0-1.0');
        INSERT INTO place_search VALUES ('P1', '東寺', '教王護国寺', 'とうじ', 'Tōji', 'Tō-ji Toji');
        INSERT INTO station_place VALUES ('S1', 'P1', 1200, 15, NULL, NULL, 1, NULL);
        INSERT INTO station_place VALUES ('S2', 'P1', 300, 4, 'S1', 2, 1, NULL);
        INSERT INTO photo VALUES ('Toji.jpg', 'place', 'P1', 0, '東寺', 'Tō-ji', 'https://upload.wikimedia.org/960.jpg',
            NULL, 960, 640, 'Someone', NULL, 'CC BY-SA 4.0', NULL, 'https://commons.wikimedia.org/wiki/File:Toji.jpg',
            '2026-12-21');
        """

    static func schema() throws -> String {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appending(path: "scripts/data/schema.sql")
        return try String(contentsOf: url, encoding: .utf8)
    }

    static func make(latest: Bool) throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".sqlite")
        var handle: OpaquePointer?
        guard sqlite3_open(url.path, &handle) == SQLITE_OK, let handle else { throw FixtureError.open }
        defer { sqlite3_close(handle) }
        try run(
            try schema().replacingOccurrences(of: "('station', 'town')", with: "('station', 'town', 'place')"),
            on: handle)
        try setCity(latest, on: handle)
        let insert =
            latest
            ? rows
            : rows.replacingOccurrences(of: "name_formal, city_ja, city_en,", with: "name_formal,")
                .replacingOccurrences(of: "'教王護国寺', '京都市南区', 'Minami-ku, Kyoto',", with: "'教王護国寺',")
        try run(insert, on: handle)
        if latest {
            try addWebsite(on: handle)
            try run(placeSource, on: handle)
        }
        return url
    }

    static let placeSource = """
        INSERT INTO text_notice (id, body_ja, body_en) VALUES (1, '出典：ウィキペディア', 'Source: Wikipedia');
        INSERT INTO text_source VALUES ('place', 'P1', 'S1', '東寺', 'https://ja.wikipedia.org/wiki/東寺',
            'https://ja.wikipedia.org/w/index.php?title=東寺&action=history', 1, NULL, 'CC BY-SA 4.0',
            'https://creativecommons.org/licenses/by-sa/4.0/', 1);
        """

    static func setCity(_ present: Bool, on handle: OpaquePointer) throws {
        let hasCity = try columns(of: "place", on: handle).contains("city_ja")
        if present && !hasCity {
            try run("ALTER TABLE place ADD COLUMN city_ja TEXT; ALTER TABLE place ADD COLUMN city_en TEXT;", on: handle)
        }
        if !present && hasCity {
            try run("ALTER TABLE place DROP COLUMN city_ja; ALTER TABLE place DROP COLUMN city_en;", on: handle)
        }
    }

    static func addWebsite(on handle: OpaquePointer) throws {
        if !(try columns(of: "place", on: handle).contains("website")) {
            try run("ALTER TABLE place ADD COLUMN website TEXT;", on: handle)
        }
        try run("UPDATE place SET website = 'https://toji.or.jp/' WHERE id = 'P1';", on: handle)
    }

    static func run(_ sql: String, on handle: OpaquePointer) throws {
        guard sqlite3_exec(handle, sql, nil, nil, nil) == SQLITE_OK else {
            throw FixtureError.sql(String(cString: sqlite3_errmsg(handle)))
        }
    }

    static func columns(of table: String, on handle: OpaquePointer) throws -> [String] {
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(handle, "PRAGMA table_info(\(table))", -1, &statement, nil) == SQLITE_OK,
            let statement
        else { throw FixtureError.sql(String(cString: sqlite3_errmsg(handle))) }
        defer { sqlite3_finalize(statement) }
        var names: [String] = []
        while sqlite3_step(statement) == SQLITE_ROW {
            names.append(String(cString: sqlite3_column_text(statement, 1)))
        }
        return names
    }
}

enum FixtureError: Error {
    case open
    case sql(String)
}

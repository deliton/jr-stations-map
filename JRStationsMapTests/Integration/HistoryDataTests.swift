import Foundation
import SQLite3
import Testing

@testable import JRStationsMap

struct HistoryDataTests {
    static let rows = """
        INSERT INTO town VALUES ('T1', '南区', 'Minami Ward', 'https://w', 'https://h', 1, 'CC BY-SA 4.0');
        INSERT INTO station_town VALUES ('S1', 'T1');
        INSERT INTO town_highlight (town_id, seq, body_ja, body_en, source_id)
        VALUES ('T1', 0, '1934年、台風が来た。', 'In 1934, a typhoon came.', 'S2');
        INSERT INTO town_highlight (town_id, seq, body_ja, body_en, source_id)
        VALUES ('T1', 1, '南は商人の町だった。', NULL, 'S2');
        INSERT INTO story (id, title_ja, title_en, intro_ja, intro_en, source_ids)
        VALUES ('S1', '門のそば', 'Beside the gate', '寺に近い。', NULL, 'S1 S2');
        """

    static func make(latest: Bool) throws -> StationLibrary {
        let url = try FixtureDatabase.make(latest: true)
        var handle: OpaquePointer?
        guard sqlite3_open(url.path, &handle) == SQLITE_OK, let handle else { throw FixtureError.open }
        defer { sqlite3_close(handle) }
        try FixtureDatabase.run(rows, on: handle)
        if latest {
            try addColumns(on: handle)
        }
        return try StationLibrary(url: url)
    }

    static func addColumns(on handle: OpaquePointer) throws {
        let story = try FixtureDatabase.columns(of: "story", on: handle)
        if !story.contains("today_ja") {
            try FixtureDatabase.run(
                "ALTER TABLE story ADD COLUMN today_ja TEXT; ALTER TABLE story ADD COLUMN today_en TEXT;", on: handle
            )
        }
        if !(try FixtureDatabase.columns(of: "town_highlight", on: handle).contains("title_ja")) {
            try FixtureDatabase.run(
                """
                ALTER TABLE town_highlight ADD COLUMN title_ja TEXT;
                ALTER TABLE town_highlight ADD COLUMN title_en TEXT;
                """,
                on: handle
            )
        }
        try FixtureDatabase.run(
            """
            UPDATE story SET today_ja = '今の駅舎は1997年から。', today_en = 'Today''s building is from 1997.';
            UPDATE town_highlight SET title_ja = '商人の町', title_en = 'A town of merchants' WHERE seq = 1;
            """,
            on: handle
        )
    }

    @Test func todayAndCuriosityTitlesAreReadWhenTheDataHasThem() async throws {
        let history = try await Self.make(latest: true).history(stationID: "S1")
        let story = try #require(history.story)
        #expect(story.title == LocalizedText(japanese: "門のそば", english: "Beside the gate"))
        #expect(story.intro == LocalizedText(japanese: "寺に近い。", english: "寺に近い。"))
        #expect(story.today?.english == "Today's building is from 1997.")
        let highlights = try #require(history.town?.highlights)
        #expect(highlights.map(\.title?.english) == [nil, "A town of merchants"])
        #expect(highlights.map(\.sourceID) == ["S2", "S2"])
        #expect(!history.isEmpty)
    }

    @Test func olderDataWithoutThoseColumnsStillLoads() async throws {
        let history = try await Self.make(latest: false).history(stationID: "S1")
        #expect(history.story?.title?.english == "Beside the gate")
        #expect(history.story?.today == nil)
        #expect(history.town?.highlights.allSatisfy { $0.title == nil } == true)
        #expect(history.town?.highlights.last?.text.english == "南は商人の町だった。")
    }

    @Test func aStationWithoutAStoryHasNone() async throws {
        let history = try await Self.make(latest: true).history(stationID: "S2")
        #expect(history.story == nil)
        #expect(history.isEmpty)
    }
}

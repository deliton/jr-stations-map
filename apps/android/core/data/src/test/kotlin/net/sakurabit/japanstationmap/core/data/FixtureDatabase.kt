package net.sakurabit.japanstationmap.core.data

import androidx.sqlite.SQLiteConnection
import androidx.sqlite.driver.bundled.BundledSQLiteDriver
import androidx.sqlite.execSQL
import java.io.File

object FixtureDatabase {
    private const val OPERATOR_AND_STATIONS = """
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
    """

    private const val PLACE = """
        INSERT INTO place (id, category, name_ja, name_en, name_formal, city_ja, city_en, lat, lon, founded,
            height_m, heritage, summary_ja, summary_en, history_ja_md, history_en_md, notes_ja_md, notes_en_md,
            website, source, license)
        VALUES ('P1', 'temple', '東寺', 'Tō-ji', '教王護国寺', '京都市南区', 'Minami-ku, Kyoto', 34.980, 135.747, '796',
            54.8, 'world_heritage', '真言宗の寺。', 'A Shingon temple.', '796年に創建。', 'Founded in 796.',
            '毎月21日は市', 'Market on the 21st', 'https://toji.or.jp/', 'test', 'CC0-1.0');
        INSERT INTO place_search VALUES ('P1', '東寺', '教王護国寺', 'とうじ', 'Tōji', 'Tō-ji Toji');
        INSERT INTO station_place VALUES ('S1', 'P1', 1200, 15, NULL, NULL, 1, NULL);
        INSERT INTO station_place VALUES ('S2', 'P1', 300, 4, 'S1', 2, 1, NULL);
        INSERT INTO photo VALUES ('Toji.jpg', 'place', 'P1', 0, '東寺', 'Tō-ji',
            'https://upload.wikimedia.org/960.jpg', NULL, 960, 640, 'Someone', NULL, 'CC BY-SA 4.0', NULL,
            'https://commons.wikimedia.org/wiki/File:Toji.jpg', '2026-12-21');
        INSERT INTO text_notice (id, body_ja, body_en) VALUES (1, '出典：ウィキペディア', 'Source: Wikipedia');
        INSERT INTO text_source VALUES ('place', 'P1', 'S1', '東寺', 'https://ja.wikipedia.org/wiki/東寺',
            'https://ja.wikipedia.org/w/index.php?title=東寺&action=history', 1, NULL, 'CC BY-SA 4.0',
            'https://creativecommons.org/licenses/by-sa/4.0/', 1);
    """

    private const val HISTORY = """
        INSERT INTO town VALUES ('T1', '南区', 'Minami Ward', 'https://w', 'https://h', 1, 'CC BY-SA 4.0');
        INSERT INTO station_town VALUES ('S1', 'T1');
        INSERT INTO town_highlight (town_id, seq, body_ja, body_en, source_id)
        VALUES ('T1', 0, '1934年、台風が来た。', 'In 1934, a typhoon came.', 'S2');
        INSERT INTO town_highlight (town_id, seq, title_ja, title_en, body_ja, body_en, source_id)
        VALUES ('T1', 1, '商人の町', 'A town of merchants', '南は商人の町だった。', NULL, 'S2');
        INSERT INTO story (id, title_ja, title_en, intro_ja, intro_en, today_ja, today_en, source_ids)
        VALUES ('S1', '門のそば', 'Beside the gate', '寺に近い。', NULL, '今の駅舎は1997年から。',
            'Today''s building is from 1997.', 'S1 S2');
    """

    private const val OLDER = """
        ALTER TABLE place DROP COLUMN city_ja;
        ALTER TABLE place DROP COLUMN city_en;
        ALTER TABLE place DROP COLUMN website;
        ALTER TABLE station_place DROP COLUMN ferry_min;
        ALTER TABLE story DROP COLUMN today_ja;
        ALTER TABLE story DROP COLUMN today_en;
        ALTER TABLE town_highlight DROP COLUMN title_ja;
        ALTER TABLE town_highlight DROP COLUMN title_en;
        DELETE FROM text_source;
    """

    fun empty(): File = File.createTempFile("stations", ".sqlite").apply { deleteOnExit() }

    fun make(latest: Boolean = true): File {
        val file = empty()
        val schema = File(checkNotNull(System.getProperty("jr.repository")), "scripts/data/schema.sql").readText()
        BundledSQLiteDriver().open(file.path).use { connection ->
            val scripts = listOf(schema, OPERATOR_AND_STATIONS, PLACE, HISTORY)
            (if (latest) scripts else scripts + withoutChecks(OLDER)).forEach { run(it, connection) }
        }
        return file
    }

    private fun withoutChecks(script: String): String = script.replace(
        "ALTER TABLE station_place DROP COLUMN ferry_min;",
        """
            CREATE TABLE older_place AS SELECT station_id, place_id, distance_m, walk_min, via_station_id, stops, rank
                FROM station_place;
            DROP TABLE station_place;
            ALTER TABLE older_place RENAME TO station_place;
        """,
    )

    private fun run(script: String, connection: SQLiteConnection) =
        script.split(";\n").map { it.trim() }.filter { it.isNotEmpty() }.forEach(connection::execSQL)
}

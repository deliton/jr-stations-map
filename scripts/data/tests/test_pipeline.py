import json
import sqlite3
import tempfile
import unittest
from pathlib import Path
from unittest import mock

import build_db
import dataset
import diff
import manifest
import refresh
import search_db

from tests import fixtures, text_fixtures


class PipelineTests(unittest.TestCase):
    def setUp(self) -> None:
        self.folder = tempfile.TemporaryDirectory()
        self.root = Path(self.folder.name)
        self.data = self.root / "data"
        self.database = self.root / "app" / "jr-stations.sqlite"
        self.new = refresh.collect(
            fixtures.SECTIONS, fixtures.OTHER_STATIONS, request=fixtures.fake_request, locate=fixtures.locate
        )

    def tearDown(self) -> None:
        self.folder.cleanup()

    def query(self, sql: str) -> list[tuple]:
        connection = sqlite3.connect(self.database)
        try:
            return connection.execute(sql).fetchall()
        finally:
            connection.close()

    def test_stations_missing_from_the_operator_query_come_in_from_n02(self) -> None:
        new = refresh.collect(
            fixtures.SECTIONS,
            fixtures.OTHER_STATIONS,
            request=fixtures.fake_request,
            features=fixtures.JR_STATIONS,
            locate=fixtures.locate,
        )
        operators = {s["id"]: s["operators"] for s in new["stations"]}
        self.assertEqual(operators["Q11"], ["jr-west"])
        self.assertEqual(operators["Q7"], ["jr-central", "jr-west"])
        self.assertEqual(new["coverage"]["all"]["stations"], self.new["coverage"]["all"]["stations"] + 1)

    def test_first_refresh_writes_data_and_database(self) -> None:
        changed, report = refresh.refresh(self.data, self.database, "2027-01-01", self.new, "N02-26")
        self.assertTrue(changed)
        self.assertIn("4 added, 0 removed, 0 changed", report)
        self.assertEqual(self.query("SELECT COUNT(*) FROM station"), [(4,)])
        self.assertEqual(
            self.query("SELECT operator_id FROM station_operator WHERE station_id = 'Q801551'"),
            [
                ("jr-central",),
                ("jr-west",),
            ],
        )
        self.assertEqual(
            self.query("SELECT author, license, checked_at FROM photo WHERE owner_type = 'station'"),
            [
                ("Example Author", "CC BY-SA 4.0", "2027-01-01"),
            ],
        )
        self.assertEqual(
            self.query("SELECT station_id FROM station_search WHERE station_search MATCH 'kyoto'"),
            [
                ("Q801551",),
            ],
        )
        self.assertEqual(self.query("PRAGMA user_version"), [(10,)])
        self.assertEqual(build_db.check(self.data, self.database), [])

    def test_search_finds_lines_by_reading_and_english(self) -> None:
        refresh.refresh(self.data, self.database, "2027-01-01", self.new, "N02-26")
        for term in ("山陽本線", "さんようほんせん", "sanyo", "sanyohonsen", "san", "main"):
            with self.subTest(term=term):
                self.assertEqual(
                    self.query(f"SELECT line_id FROM line_search WHERE line_search MATCH '\"{term}\"*'"),
                    [("Q900-jr-west",)],
                )
        self.assertEqual(build_db.check(self.data, self.database), [])

    def test_search_finds_places_by_formal_name_reading_and_english(self) -> None:
        refresh.refresh(self.data, self.database, "2027-01-01", self.new, "N02-26")
        for term in ("東寺", "教王護国寺", "とうじ", "toji"):
            with self.subTest(term=term):
                self.assertEqual(
                    self.query(f"SELECT place_id FROM place_search WHERE place_search MATCH '\"{term}\"*'"),
                    [("Q70001",)],
                )
        self.assertEqual(
            self.query("SELECT place_id FROM place_search WHERE place_search MATCH 'kyoto*' ORDER BY place_id"),
            [("Q70002",), ("osm:way/501",)],
        )
        self.assertEqual(
            self.query(
                "SELECT place_id, name_kana, name_romaji FROM place_search "
                "WHERE name_kana IS NOT NULL ORDER BY place_id"
            ),
            [
                ("Q70001", "とうじ", "Tōji"),
                ("Q70010", "やまざきおんせん", "Yamazakionsen"),
                ("osm:way/501", "きょうとらーめんこうじ", "Kyōtorāmenkōji"),
            ],
        )
        self.assertEqual(
            self.query("SELECT place_id FROM place_search WHERE place_search MATCH 'name_en:toji'"),
            [("Q70001",)],
        )

    def test_search_finds_stations_by_romaji(self) -> None:
        refresh.refresh(self.data, self.database, "2027-01-01", self.new, "N02-26")
        self.assertEqual(
            self.query("SELECT station_id FROM station_search WHERE station_search MATCH 'name_romaji:kyoto*'"),
            [("Q801551",)],
        )

    def test_joined_spellings_drop_hyphens_and_apostrophes(self) -> None:
        self.assertEqual(search_db.searchable("Shin\u2010Ōsaka Station"), "Shin\u2010Ōsaka Station ShinŌsaka Station")
        self.assertEqual(search_db.searchable("San’yō Main Line"), "San’yō Main Line Sanyō Main Line")
        self.assertEqual(search_db.searchable("Kyoto Tower"), "Kyoto Tower")
        self.assertIsNone(search_db.searchable(None))

    def write_text(self, records: dict[str, dict]) -> None:
        for name, record in records.items():
            path = self.data / "text" / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(json.dumps(record, ensure_ascii=False), encoding="utf-8")

    def test_town_text_reaches_the_database(self) -> None:
        refresh.refresh(self.data, self.database, "2027-01-01", self.new, "N02-26")
        town = text_fixtures.town_record("Q93")
        self.write_text(
            {
                "towns/Q93.json": town,
                "towns/Q94.json": town | {"town_id": "Q94", "status": "dry-run"},
                "stations/Q801551.json": text_fixtures.station_record("Q801551", town="Q93"),
                "stations/Q1.json": text_fixtures.station_record("Q1", town="Q93"),
                "stations/Q801046.json": text_fixtures.station_record("Q801046", town="Q94"),
            }
        )
        build_db.build(self.data, self.database)
        self.assertEqual(self.query("SELECT id, name_ja, name_en, revision FROM town"), [("Q93", "西市", "Nishi", 7)])
        self.assertEqual(
            self.query("SELECT year, body_ja, body_en, source_id FROM town_event"),
            [(1919, "西市となる。", "Nishi becomes a city.", "S1")],
        )
        self.assertEqual(
            self.query("SELECT seq, body_ja, body_en, source_id FROM town_highlight"),
            [(0, "祭りが始まった。", None, "S1")],
        )
        self.assertEqual(
            self.query("SELECT owner_id, url, license_url FROM text_source WHERE owner_type = 'town'"),
            [("Q93", "https://ja.wikipedia.org/wiki/x", "https://creativecommons.org/licenses/by-sa/4.0/deed.ja")],
        )
        self.assertEqual(self.query("SELECT station_id, town_id FROM station_town"), [("Q801551", "Q93")])
        self.assertEqual(build_db.check(self.data, self.database), [])

    def test_story_titles_readings_and_place_history_reach_the_database(self) -> None:
        refresh.refresh(self.data, self.database, "2027-01-01", self.new, "N02-26")
        town = text_fixtures.town_record("Q93")
        town["highlights"][0] |= {"title_ja": "祭り", "title_en": "A festival"}
        station = text_fixtures.station_record("Q7", town="Q93") | {
            "name_ja": "西駅",
            "kana": {"name_ja": "西駅", "kana": "にしえき"},
            "story": text_fixtures.story()
            | {"today": {"ja": "駅舎は리ニューアルされた。", "en": "Renewed.", "quotes": [], "sources": ["S1"]}},
        }
        self.write_text(
            {
                "towns/Q93.json": town,
                "stations/Q7.json": station,
                "stations/Q8.json": text_fixtures.station_record("Q8", town=None)
                | {"kana": {"name_ja": "西駅", "kana": "にしえき"}},
                "places/Q70001.json": text_fixtures.place_record(
                    "Q70001", ["東寺は796年に建てられた。"], ["Built in 796."]
                ),
                "places/Q70002.json": text_fixtures.place_record("Q70002", ["一。", "二。"], ["One.", None]),
                "places/Q99999.json": text_fixtures.place_record("Q99999", ["なし。"], ["None."]),
            }
        )
        build_db.build(self.data, self.database)
        self.assertEqual(
            self.query(
                "SELECT id, name_kana, name_romaji, building_year FROM station WHERE id IN ('Q7', 'Q8') ORDER BY id"
            ),
            [("Q7", "にしえき", "Nishi-eki", 2019), ("Q8", None, None, None)],
        )
        self.assertEqual(self.query("SELECT name_kana FROM station_search WHERE station_id = 'Q7'"), [("にしえき",)])
        self.assertEqual(
            self.query("SELECT * FROM story"),
            [("Q7", "港の町", "A harbor town", "港の町である。", None, None, None, "S1 S2")],
        )
        self.assertEqual(
            self.query("SELECT seq, term_ja FROM station_glossary_term WHERE station_id = 'Q7' ORDER BY seq"),
            [(0, "羅城門"), (1, "町村制"), (2, "語2"), (3, "語3"), (4, "語4"), (5, "語5")],
        )
        self.assertEqual(
            self.query("SELECT title_ja, title_en, body_ja FROM town_highlight"),
            [("祭り", "A festival", "祭りが始まった。")],
        )
        self.assertEqual(
            self.query(
                "SELECT id, history_ja_md, history_en_md FROM place WHERE history_ja_md IS NOT NULL ORDER BY id"
            ),
            [("Q70001", "東寺は796年に建てられた。", "Built in 796."), ("Q70002", "一。\n\n二。", None)],
        )
        self.assertEqual(
            self.query(
                "SELECT owner_type, owner_id, source_id, title FROM text_source WHERE owner_id IN ('Q7', 'Q70001')"
            ),
            [("station", "Q7", "S1", "京都駅"), ("station", "Q7", "S2", "西市"), ("place", "Q70001", "S1", "東寺")],
        )
        self.assertEqual(build_db.check(self.data, self.database), [])

    def test_station_text_reaches_the_database(self) -> None:
        refresh.refresh(self.data, self.database, "2027-01-01", self.new, "N02-26")
        self.write_text(
            {
                "towns/Q93.json": text_fixtures.town_record("Q93"),
                "stations/Q801551.json": text_fixtures.station_record("Q801551", town="Q93"),
                "stations/Q7.json": text_fixtures.station_record("Q7", town=None) | {"about": None, "glossary": []},
                "stations/Q8.json": text_fixtures.station_record("Q8", town="Q93") | {"status": "dry-run"},
                "stations/Q1.json": text_fixtures.station_record("Q1", town="Q93"),
            }
        )
        build_db.build(self.data, self.database)
        self.assertEqual(
            self.query("SELECT id, about_ja, about_en FROM station WHERE about_ja IS NOT NULL"),
            [("Q801551", "京都駅は京都市にある駅である。", "Kyōto Station is a station in Kyoto.")],
        )
        self.assertEqual(
            self.query("SELECT station_id, seq, year, body_ja, body_en, source_id FROM station_event ORDER BY 1, 2"),
            [
                ("Q7", 0, 1877, "駅が開業する。", "The station opens.", "S1"),
                ("Q7", 1, 1997, "現在の駅舎が完成する。", None, "S1"),
                ("Q801551", 0, 1877, "駅が開業する。", "The station opens.", "S1"),
                ("Q801551", 1, 1997, "現在の駅舎が完成する。", None, "S1"),
            ],
        )
        self.assertEqual(
            self.query("SELECT * FROM station_glossary_term"),
            [("Q801551", 0, "羅城門", "らじょうもん", "Rajōmon", "平安京の南の門である。", None, "S1")],
        )
        self.assertEqual(
            self.query(
                "SELECT owner_type, owner_id, source_id, title, revision, license, notice_id FROM text_source "
                "ORDER BY 1, 2"
            ),
            [
                ("station", "Q7", "S1", "京都駅", 42, "CC BY-SA 4.0", 1),
                ("station", "Q801551", "S1", "京都駅", 42, "CC BY-SA 4.0", 1),
                ("town", "Q93", "S1", "西市", 7, "CC BY-SA 4.0", 1),
            ],
        )
        self.assertEqual(
            self.query("SELECT * FROM text_notice"), [(1, text_fixtures.NOTICE["ja"], text_fixtures.NOTICE["en"])]
        )
        self.assertEqual(self.query("PRAGMA user_version"), [(10,)])
        self.assertEqual(build_db.check(self.data, self.database), [])

    def test_a_station_without_text_takes_the_text_of_its_company_item(self) -> None:
        refresh.refresh(self.data, self.database, "2027-01-01", self.new, "N02-26")
        company = text_fixtures.station_record("Q42", town="Q93")
        company["about"] = {"ja": "JR西日本の京都駅である。", "en": None, "quotes": []}
        self.write_text(
            {
                "towns/Q93.json": text_fixtures.town_record("Q93"),
                "stations/Q42.json": company,
                "stations/Q7.json": text_fixtures.station_record("Q7", town="Q93"),
            }
        )
        build_db.build(self.data, self.database)
        self.assertEqual(
            self.query("SELECT id, about_ja FROM station WHERE about_ja IS NOT NULL ORDER BY id"),
            [
                ("Q42", "JR西日本の京都駅である。"),
                ("Q7", "京都駅は京都市にある駅である。"),
                ("Q801551", "JR西日本の京都駅である。"),
            ],
        )
        self.assertEqual(
            self.query("SELECT station_id, COUNT(*) FROM station_event GROUP BY station_id ORDER BY 1"),
            [("Q42", 2), ("Q7", 2), ("Q801551", 2)],
        )
        self.assertEqual(
            self.query("SELECT owner_id FROM text_source WHERE owner_type = 'station' ORDER BY 1"),
            [("Q42",), ("Q7",), ("Q801551",)],
        )
        self.assertEqual(
            self.query("SELECT station_id, town_id FROM station_town ORDER BY station_id"),
            [("Q42", "Q93"), ("Q7", "Q93"), ("Q801551", "Q93")],
        )

    def test_a_station_with_its_own_text_keeps_it(self) -> None:
        refresh.refresh(self.data, self.database, "2027-01-01", self.new, "N02-26")
        company = text_fixtures.station_record("Q42", town=None) | {"timeline": []}
        self.write_text(
            {
                "stations/Q42.json": company,
                "stations/Q801551.json": text_fixtures.station_record("Q801551", town=None) | {"glossary": []},
            }
        )
        build_db.build(self.data, self.database)
        self.assertEqual(
            self.query("SELECT station_id, COUNT(*) FROM station_event GROUP BY station_id"), [("Q801551", 2)]
        )
        self.assertEqual(self.query("SELECT station_id FROM station_glossary_term"), [("Q42",)])

    def test_check_finds_station_text_that_changed(self) -> None:
        refresh.refresh(self.data, self.database, "2027-01-01", self.new, "N02-26")
        record = text_fixtures.station_record("Q801551", town=None)
        self.write_text({"stations/Q801551.json": record})
        build_db.build(self.data, self.database)
        record["timeline"][0]["en"] = "The station opened."
        self.write_text({"stations/Q801551.json": record})
        self.assertEqual(
            build_db.check(self.data, self.database),
            [f"{self.database}: station_event differs from data/"],
        )

    def test_lines_and_shapes_reach_the_database(self) -> None:
        refresh.refresh(self.data, self.database, "2027-01-01", self.new, "N02-26")
        self.assertEqual(
            self.query("SELECT id, operator_id, name_en, kind, color FROM line"),
            [
                ("Q900-jr-west", "jr-west", "San'yō Main Line", "conventional", "0072BC"),
            ],
        )
        self.assertEqual(
            self.query("SELECT station_id, seq, station_code, branch FROM line_station ORDER BY seq"),
            [
                ("Q801551", 1, "JR-A31", None),
                ("Q7", 2, "JR-A32", None),
                ("Q8", 3, "JR-A33", None),
            ],
        )
        self.assertEqual(
            self.query("SELECT zoom, match, source, license FROM line_shape ORDER BY zoom"),
            [
                (0, "name", "mlit-N02-26", "CC-BY-4.0"),
                (10, "name", "mlit-N02-26", "CC-BY-4.0"),
            ],
        )
        self.assertEqual(
            self.query("SELECT toward_start_ja, toward_start_en, toward_end_ja, toward_end_en FROM line"),
            [("京都", "Kyōto", "東", None)],
        )
        self.assertEqual(
            self.query(
                "SELECT name_romaji, prefecture_ja, prefecture_en, city_ja, city_en FROM station WHERE id = 'Q801551'"
            ),
            [("Kyōto-eki", "京都府", "Kyoto Prefecture", "京都市下京区", "Shimogyō-ku, Kyoto")],
        )
        self.assertEqual(
            self.query("SELECT * FROM station_other_line ORDER BY operator_name_ja"),
            [
                ("Q801551", "京都市交通局", "Kyoto Municipal Transportation Bureau", "烏丸線", "Karasuma Line"),
                ("Q801551", "近畿日本鉄道", "Kintetsu Railway", "近鉄京都線", "Kintetsu Kyoto Line"),
            ],
        )
        self.assertEqual(
            self.query("SELECT station_numbers, telegraph_code, other_codes FROM station WHERE id = 'Q8'"),
            [
                ("JR-A33", None, "HGS"),
            ],
        )
        self.assertEqual(self.query("SELECT value FROM dataset_meta WHERE key = 'mlit_edition'"), [("N02-26",)])
        attribution = self.query("SELECT value FROM dataset_meta WHERE key = 'attribution'")[0][0]
        self.assertIn("国土数値情報（鉄道データ）", attribution)
        self.assertIn("CC BY 4.0", attribution)

    def test_second_refresh_with_same_sources_changes_nothing(self) -> None:
        refresh.refresh(self.data, self.database, "2027-01-01", self.new, "N02-26")
        before = self.database.read_bytes()
        changed, report = refresh.refresh(self.data, self.database, "2027-02-01", self.new, "N02-26")
        self.assertFalse(changed)
        self.assertIn("0 added, 0 removed, 0 changed", report)
        self.assertEqual(self.database.read_bytes(), before)
        self.assertEqual(dataset.read(self.data, "meta", {})["fetched_on"], "2027-01-01")

    def test_renamed_station_is_reported_as_changed(self) -> None:
        refresh.refresh(self.data, self.database, "2027-01-01", self.new, "N02-26")
        self.new["stations"][3]["name_en"] = "Kyoto"
        changed, report = refresh.refresh(self.data, self.database, "2027-02-01", self.new, "N02-26")
        self.assertTrue(changed)
        self.assertIn("- changed: Q801551 京都駅 (name_en)", report)

    def test_check_finds_a_database_that_drifted_from_data(self) -> None:
        refresh.refresh(self.data, self.database, "2027-01-01", self.new, "N02-26")
        connection = sqlite3.connect(self.database)
        connection.execute("UPDATE station SET name_en = 'Edited' WHERE id = 'Q42'")
        connection.commit()
        connection.close()
        self.assertEqual(build_db.check(self.data, self.database), [f"{self.database}: station differs from data/"])
        self.assertEqual(build_db.main(["--data", str(self.data), "--database", str(self.database), "--check"]), 1)

    def test_build_command_and_missing_database(self) -> None:
        refresh.refresh(self.data, self.database, "2027-01-01", self.new, "N02-26")
        other = self.root / "other.sqlite"
        self.assertEqual(build_db.check(self.data, other), [f"{other} does not exist"])
        self.assertEqual(build_db.main(["--data", str(self.data), "--database", str(other)]), 0)
        self.assertEqual(build_db.main(["--data", str(self.data), "--database", str(other), "--check"]), 0)

    def test_coverage_counts_each_operator(self) -> None:
        coverage = self.new["coverage"]
        self.assertEqual(coverage["jr-west"]["stations"], 4)
        self.assertEqual(coverage["jr-west"]["open"], 3)
        self.assertEqual(coverage["jr-west"]["shown_on_a_line"], 3)
        self.assertEqual(coverage["jr-west"]["lines"], 1)
        self.assertEqual(coverage["jr-west"]["lines_in_one_piece"], 1)
        self.assertEqual(coverage["jr-west"]["lines_with_shape"], 1)
        self.assertEqual(coverage["jr-central"]["photo"], 1)
        self.assertEqual(coverage["jr-east"]["stations"], 0)
        self.assertEqual(coverage["all"]["kana"], 1)
        self.assertEqual(coverage["all"]["numbers"], 3)
        self.assertEqual(coverage["all"]["telegraph"], 1)
        notice = refresh.notices(coverage)[3]
        self.assertTrue(notice.startswith("::notice title=Wikidata jr-west::"))
        self.assertIn("coordinates 3", notice)
        self.assertEqual(coverage["all"]["city"], 2)
        self.assertEqual(coverage["all"]["prefecture"], 2)
        self.assertEqual(coverage["all"]["romaji"], 1)
        self.assertEqual(coverage["all"]["shown_with_other_lines"], 1)

    def test_long_change_lists_are_cut(self) -> None:
        rows = [{"id": f"Q{n}", "name_en": str(n)} for n in range(diff.LIST_LIMIT + 5)]
        lines = diff.section("Stations", diff.compare([], rows), {}, {r["id"]: r for r in rows})
        self.assertEqual(lines[-2], "- and 5 more")
        self.assertEqual(diff.label(None, "Q1"), "Q1")

    def test_main_writes_report_pr_body_and_output(self) -> None:
        report = self.root / "report.md"
        body = self.root / "body.md"
        output = self.root / "output"
        args = ["--data", str(self.data), "--database", str(self.database), "--report", str(report)]
        args += ["--pr-body", str(body), "--today", "2027-01-01"]
        with (
            mock.patch.object(refresh, "collect", return_value=self.new),
            mock.patch.object(refresh.mlit, "latest", return_value=("N02-26", b"")),
            mock.patch.object(refresh.n03, "Areas", return_value=fixtures.MAPS),
            mock.patch.object(refresh.mlit, "jr_sections", return_value=fixtures.SECTIONS),
            mock.patch.object(refresh.mlit, "other_stations", return_value=fixtures.OTHER_STATIONS),
            mock.patch.object(refresh.mlit, "jr_stations", return_value=[]),
            mock.patch.dict("os.environ", {"GITHUB_OUTPUT": str(output)}),
            mock.patch("sys.stdout"),
        ):
            self.assertEqual(refresh.main(args), 0)
        self.assertIn("### Coverage", report.read_text())
        for section in ("## Before", "## After", "## How", "## Verification", "## Not verified"):
            self.assertIn(section, body.read_text())
        self.assertEqual(output.read_text(), "changed=true\n")

    def test_manifest_names_the_release_after_the_fetch_date(self) -> None:
        refresh.refresh(self.data, self.database, "2027-01-01", self.new, "N02-26")
        out = self.root / "release" / "manifest.json"
        with mock.patch("sys.stdout"):
            self.assertEqual(
                manifest.main(["--data", str(self.data), "--database", str(self.database), "--out", str(out)]), 0
            )
        content = manifest.manifest(self.data, self.database)
        self.assertEqual(content["tag"], "data-2027.01.01")
        self.assertEqual(content["size"], self.database.stat().st_size)
        self.assertIn(content["sha256"], (out.parent / "release-notes.md").read_text())


if __name__ == "__main__":
    unittest.main()

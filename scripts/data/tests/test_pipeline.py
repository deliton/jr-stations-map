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

from tests import fixtures


class PipelineTests(unittest.TestCase):
    def setUp(self) -> None:
        self.folder = tempfile.TemporaryDirectory()
        self.root = Path(self.folder.name)
        self.data = self.root / "data"
        self.database = self.root / "app" / "jr-stations.sqlite"
        self.new = refresh.collect(fixtures.SECTIONS, fixtures.OTHER_STATIONS, request=fixtures.fake_request)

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
            fixtures.SECTIONS, fixtures.OTHER_STATIONS, request=fixtures.fake_request, features=fixtures.JR_STATIONS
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
            self.query("SELECT author, license, checked_at FROM photo"),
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
        self.assertEqual(self.query("PRAGMA user_version"), [(2,)])
        self.assertEqual(build_db.check(self.data, self.database), [])

    def test_town_text_reaches_the_database(self) -> None:
        refresh.refresh(self.data, self.database, "2027-01-01", self.new, "N02-26")
        source = {
            "url": "https://ja.wikipedia.org/wiki/x",
            "history_url": "https://ja.wikipedia.org/w/index.php?title=x&action=history",
            "revision": 7,
            "license": "CC BY-SA 4.0",
        }
        town = {
            "town_id": "Q93",
            "name_ja": "西市",
            "name_en": "Nishi",
            "status": "ai",
            "sources": [source],
            "timeline": [{"year": 1919, "ja": "西市となる。", "en": "Nishi becomes a city."}],
            "highlights": [{"ja": "祭りが始まった。", "en": None}],
        }
        records = {
            "towns/Q93.json": town,
            "towns/Q94.json": town | {"town_id": "Q94", "status": "dry-run"},
            "stations/Q801551.json": {"station_id": "Q801551", "status": "ai", "town": "Q93"},
            "stations/Q1.json": {"station_id": "Q1", "status": "ai", "town": "Q93"},
            "stations/Q801046.json": {"station_id": "Q801046", "status": "ai", "town": "Q94"},
        }
        for name, record in records.items():
            path = self.data / "text" / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(json.dumps(record, ensure_ascii=False), encoding="utf-8")
        build_db.build(self.data, self.database)
        self.assertEqual(self.query("SELECT id, name_ja, name_en, revision FROM town"), [("Q93", "西市", "Nishi", 7)])
        self.assertEqual(
            self.query("SELECT year, body_ja, body_en FROM town_event"),
            [(1919, "西市となる。", "Nishi becomes a city.")],
        )
        self.assertEqual(
            self.query("SELECT seq, body_ja, body_en FROM town_highlight"), [(0, "祭りが始まった。", None)]
        )
        self.assertEqual(self.query("SELECT station_id, town_id FROM station_town"), [("Q801551", "Q93")])
        self.assertEqual(build_db.check(self.data, self.database), [])

    def test_a_station_without_text_takes_the_town_of_its_company_items(self) -> None:
        refresh.refresh(self.data, self.database, "2027-01-01", self.new, "N02-26")
        source = {"url": "u", "history_url": "h", "revision": 1, "license": "CC BY-SA 4.0"}
        town = {
            "town_id": "Q93",
            "name_ja": "西市",
            "status": "ai",
            "sources": [source],
            "timeline": [],
            "highlights": [],
        }
        records = {
            "towns/Q93.json": town,
            "stations/Q42.json": {"station_id": "Q42", "status": "ai", "town": "Q93"},
            "stations/Q7.json": {"station_id": "Q7", "status": "ai", "town": "Q93"},
        }
        for name, record in records.items():
            path = self.data / "text" / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(json.dumps(record, ensure_ascii=False), encoding="utf-8")
        build_db.build(self.data, self.database)
        self.assertEqual(
            self.query("SELECT station_id, town_id FROM station_town ORDER BY station_id"),
            [("Q42", "Q93"), ("Q7", "Q93"), ("Q801551", "Q93")],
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
            self.query("SELECT operator_name_ja, line_name_ja FROM station_other_line ORDER BY 1"),
            [("京都市", "烏丸線"), ("近畿日本鉄道", "京都線")],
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

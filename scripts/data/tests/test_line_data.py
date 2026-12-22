import json
import sqlite3
import unittest
from pathlib import Path

import line_checks
import line_rules
import lines
import other_names
import station_rules

ROOT = Path(__file__).resolve().parents[3]
DATA = ROOT / "data"
DATABASE = ROOT / "JRStationsMap" / "Stations" / "jr-stations.sqlite"


def station(sid: str, lon: float) -> dict:
    return {
        "id": sid,
        "name_ja": f"{sid}駅",
        "name_en": None,
        "operators": ["jr-west"],
        "parent_id": None,
        "lat": 35.0,
        "lon": lon,
        "status": "open",
    }


def code(sid: str, number: str, operator: str | None = None) -> dict:
    return {"station": sid, "code": number, "line": None, "operator": operator, "kind": None}


def chain(names: str, line: str = "Q1") -> list[dict]:
    return [{"station": a, "adjacent": b, "line": line} for a, b in zip(names, names[1:], strict=False)]


def source(names: str, codes: list[dict], operators: list[dict] = ()) -> dict:
    item = {"id": "Q1", "name_ja": "山陽本線", "name_en": None, "color": None, "operators": ["jr-west"], "types": []}
    return {
        "operators": list(operators),
        "stations": [station(s, 135.0 - index / 10) for index, s in enumerate(names)],
        "codes": codes,
        "adjacency": chain(names),
        "station_lines": [],
        "line_items": [item],
    }


class LineNumberTests(unittest.TestCase):
    def test_a_numbered_section_of_a_long_line_keeps_its_numbers(self) -> None:
        names = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghij"
        codes = [code(s, f"JR-S{index:02d}") for index, s in enumerate("ABC", start=1)]
        found, _ = lines.derive(source(names, codes))
        self.assertEqual([row["code"] for row in found[0]["stations"][:4]], ["JR-S01", "JR-S02", "JR-S03", None])

    def test_another_company_number_does_not_go_on_the_jr_line(self) -> None:
        codes = [code(s, f"TJ{index:02d}", "Q1321914") for index, s in enumerate("ABC", start=1)]
        operators = [{"id": "jr-west", "qid": "Q502125"}]
        found, _ = lines.derive(source("ABCD", codes, operators))
        self.assertEqual([row["code"] for row in found[0]["stations"]], [None, None, None, None])

    def test_a_number_with_a_branch_suffix_is_a_station_number(self) -> None:
        stations = lines.with_codes([{"id": "A"}], [code("A", "G11-1")])
        self.assertEqual((stations[0]["station_numbers"], lines.prefix("G11-1")), (["G11-1"], "G"))
        self.assertEqual(lines.prefix("JR-A47"), "JR-A")

    def test_a_wrong_wikidata_number_is_dropped_and_the_official_one_added(self) -> None:
        codes = station_rules.without_numbers(
            [code("Q1", "CB 09"), code("Q1", "フカ")], [{"station": "Q1", "number": "CB09"}]
        )
        codes = station_rules.with_numbers(codes, [{"station": "Q1", "number": "CA09"}], {"Q1"})
        self.assertEqual([row["code"] for row in codes], ["CA09", "フカ"])


class SymbolTests(unittest.TestCase):
    def line(self, codes: list[str | None]) -> dict:
        return {"stations": [{"code": c, "branch": None} for c in codes]}

    def test_a_line_numbered_with_one_prefix_takes_it_as_its_symbol(self) -> None:
        self.assertEqual(lines.symbol(self.line(["JR-O01", "JR-O02", None])), "O")
        self.assertEqual(lines.symbol(self.line(["JY01", "JY02"])), "JY")

    def test_a_line_with_two_prefixes_or_few_numbers_has_no_symbol(self) -> None:
        self.assertIsNone(lines.symbol(self.line(["JR-A01", "JR-S02"])))
        self.assertIsNone(lines.symbol(self.line(["JR-E01", None, None])))


class CoverTests(unittest.TestCase):
    def test_the_popular_line_covers_the_official_line_only_on_its_own_section(self) -> None:
        official = {
            "id": "Q1-jr-west",
            "name_kind": "official",
            "sections": [],
            "stations": [{"station": s} for s in "ABCDE"],
        }
        other = {
            "id": "Q1-jr-central",
            "name_kind": "official",
            "sections": [],
            "stations": [{"station": s} for s in "XA"],
        }
        popular = {
            "id": "P-jr-west",
            "name_kind": "popular",
            "sections": [{"line": "Q1-jr-west", "from": "A", "to": "C"}],
            "stations": [{"station": s} for s in "ABC"],
        }
        result = {line["id"]: line for line in lines.covered([official, other, popular])}
        self.assertEqual(
            [row["covered_by"] for row in result["Q1-jr-west"]["stations"]],
            ["P-jr-west", "P-jr-west", "P-jr-west", None, None],
        )
        self.assertEqual([row["covered_by"] for row in result["Q1-jr-central"]["stations"]], [None, None])

    def popular(self, line_id: str, official: str, names: str) -> dict:
        section = {"line": official, "from": names[0], "to": names[-1]}
        stations = [{"station": s} for s in names]
        return {"id": line_id, "name_kind": "popular", "sections": [section], "stations": stations}

    def test_a_popular_line_with_the_id_of_its_official_line_is_never_covered(self) -> None:
        yamanote = self.popular("Q9-jr-east", "Q9-jr-east", "ABCDE")
        saikyo = self.popular("Q1-jr-east", "Q9-jr-east", "BCD")
        for line in lines.covered([yamanote, saikyo]):
            self.assertEqual({row["covered_by"] for row in line["stations"]}, {None}, line["id"])

    def test_the_last_section_of_a_loop_runs_back_to_its_start(self) -> None:
        loop = {
            "sections": [{"line": "L1", "from": "A", "to": "C"}, {"line": "L2", "from": "C", "to": "A"}],
            "stations": [{"station": s} for s in "ABCD"],
        }
        self.assertEqual(lines.section_stops(loop), {"L1": {"A", "B", "C"}, "L2": {"C", "D", "A"}})


class LineCheckTests(unittest.TestCase):
    def setUp(self) -> None:
        self.connection = sqlite3.connect(":memory:")
        self.connection.executescript((ROOT / "scripts" / "data" / "schema.sql").read_text(encoding="utf-8"))
        self.connection.execute("INSERT INTO operator (id, qid, name_ja) VALUES ('jr-west', 'Q1', '西日本旅客鉄道')")
        for sid in "AB":
            self.connection.execute(
                "INSERT INTO station (id, name_ja, status, source, license) VALUES (?, ?, 'open', 'wikidata', 'CC0')",
                (sid, f"{sid}駅"),
            )

    def tearDown(self) -> None:
        self.connection.close()

    def add(self, line_id: str, name_kind: str, stops: dict[str, str | None]) -> None:
        columns = "id, operator_id, name_kind, official_line_ja, name_ja, kind"
        values = (line_id, "jr-west", name_kind, line_id, line_id, "conventional")
        self.connection.execute(f"INSERT INTO line ({columns}) VALUES (?, ?, ?, ?, ?, ?)", values)
        for seq, (sid, cover) in enumerate(stops.items(), start=1):
            row = (line_id, sid, seq, cover)
            self.connection.execute(
                "INSERT INTO line_station (line_id, station_id, seq, covered_by) VALUES (?, ?, ?, ?)", row
            )

    def test_an_official_line_under_a_popular_one_is_fine(self) -> None:
        self.add("O", "official", {"A": "P", "B": None})
        self.add("P", "popular", {"A": None})
        self.assertEqual(line_checks.problems(self.connection), [])
        self.assertEqual(line_checks.without_line(self.connection), [])

    def test_a_line_that_covers_itself_is_reported_and_leaves_the_station_without_a_line(self) -> None:
        self.add("O", "official", {"A": "O", "B": None})
        self.assertEqual(
            line_checks.problems(self.connection), ["line O is hidden at A駅 by O, which is not shown there"]
        )
        self.assertEqual(line_checks.without_line(self.connection), [("A駅", "A")])

    def test_two_lines_that_cover_each_other_are_reported(self) -> None:
        self.add("O", "official", {"A": "R", "B": None})
        self.add("R", "official", {"A": "O"})
        self.assertEqual(len(line_checks.problems(self.connection)), 2)
        self.assertEqual(line_checks.without_line(self.connection), [("A駅", "A")])

    def test_a_popular_line_hidden_by_another_popular_line_is_reported(self) -> None:
        self.add("P", "popular", {"A": "R", "B": None})
        self.add("R", "popular", {"A": None})
        self.assertEqual(line_checks.problems(self.connection), ["popular line P is hidden at A駅 by R"])


class OtherNameTests(unittest.TestCase):
    items = [
        {
            "qid": "Q1",
            "name_ja": "御堂筋線",
            "name_en": "Midōsuji Line",
            "alt_ja": [],
            "operator_ja": "大阪市高速電気軌道",
            "operator_en": "Osaka Metro",
        },
        {
            "qid": "Q2",
            "name_ja": "都営地下鉄浅草線",
            "name_en": "Asakusa Line",
            "alt_ja": [],
            "operator_ja": "東京都交通局",
            "operator_en": "Toei",
        },
        {
            "qid": "Q3",
            "name_ja": "阪急京都本線",
            "name_en": "Hankyu Kyoto Main Line",
            "alt_ja": [],
            "operator_ja": "阪急電鉄",
            "operator_en": "Hankyu",
        },
        {
            "qid": "Q4",
            "name_ja": "近鉄京都線",
            "name_en": "Kintetsu Kyoto Line",
            "alt_ja": [],
            "operator_ja": "近畿日本鉄道",
            "operator_en": "Kintetsu",
        },
        {
            "qid": "Q5",
            "name_ja": "東西線",
            "name_en": "Tozai Line",
            "alt_ja": [],
            "operator_ja": "京都市交通局",
            "operator_en": "Kyoto",
        },
        {
            "qid": "Q6",
            "name_ja": "東西線",
            "name_en": "Tozai Line",
            "alt_ja": [],
            "operator_ja": "札幌市交通局",
            "operator_en": "Sapporo",
        },
        {
            "qid": "Q7",
            "name_ja": "横浜市営地下鉄ブルーライン",
            "name_en": "Blue Line",
            "alt_ja": ["横浜市営地下鉄3号線"],
            "operator_ja": "横浜市交通局",
            "operator_en": "Yokohama",
        },
    ]

    def row(self, operator: str, line: str) -> dict:
        found = other_names.named([{"station": "S", "operator_ja": operator, "line_ja": line}], self.items)
        return {key: found[0][key] for key in ("operator_ja", "operator_en", "line_ja", "line_en")}

    def test_the_mlit_line_number_is_cleaned_off_the_name(self) -> None:
        self.assertEqual(other_names.clean("1号線(御堂筋線)"), "御堂筋線")
        self.assertEqual(other_names.clean("11号線半蔵門線"), "半蔵門線")
        self.assertEqual(other_names.clean("1号線"), "1号線")

    def test_a_line_takes_its_wikidata_names(self) -> None:
        self.assertEqual(
            self.row("大阪市高速電気軌道", "1号線(御堂筋線)"),
            {
                "operator_ja": "大阪市高速電気軌道",
                "operator_en": "Osaka Metro",
                "line_ja": "御堂筋線",
                "line_en": "Midōsuji Line",
            },
        )

    def test_a_city_or_prefecture_named_as_operator_becomes_its_transport_bureau(self) -> None:
        self.assertEqual(self.row("東京都", "1号線浅草線")["operator_ja"], "東京都交通局")

    def test_the_operator_tells_lines_of_the_same_name_apart(self) -> None:
        self.assertEqual(self.row("京都市", "東西線")["operator_en"], "Kyoto")
        self.assertEqual(self.row("札幌市", "東西線")["operator_en"], "Sapporo")

    def test_a_main_line_and_a_line_number_alias_are_found(self) -> None:
        self.assertEqual(self.row("阪急電鉄", "京都線")["line_ja"], "阪急京都本線")
        self.assertEqual(self.row("横浜市", "3号線")["line_en"], "Blue Line")

    def test_a_line_wikidata_does_not_have_keeps_its_cleaned_name(self) -> None:
        self.assertEqual(
            self.row("岳南電車", "岳南鉄道線"),
            {"operator_ja": "岳南電車", "operator_en": None, "line_ja": "岳南鉄道線", "line_en": None},
        )


class BundledLineDataTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.lines = {line["id"]: line for line in json.loads((DATA / "lines.json").read_text(encoding="utf-8"))}
        cls.stations = {s["id"]: s for s in json.loads((DATA / "stations.json").read_text(encoding="utf-8"))}
        cls.others = json.loads((DATA / "other_lines.json").read_text(encoding="utf-8"))
        cls.shapes = {row["line"] for row in json.loads((DATA / "line_shapes.json").read_text(encoding="utf-8"))}

    def shown_lines(self, station_id: str) -> list[str]:
        return sorted(
            line["name_ja"]
            for line in self.lines.values()
            for row in line["stations"]
            if row["station"] == station_id and not row["covered_by"]
        )

    def codes(self, line_id: str) -> list[str | None]:
        return [row["code"] for row in self.lines[line_id]["stations"] if row["branch"] is None]

    def test_every_line_has_a_shape(self) -> None:
        self.assertEqual(sorted(line["name_ja"] for key, line in self.lines.items() if key not in self.shapes), [])

    def test_naruto_and_miyazaki_airport_lines_hold_only_their_own_stations(self) -> None:
        names = {
            key: [self.stations[row["station"]]["name_ja"] for row in self.lines[key]["stations"]]
            for key in ("Q861091-jr-shikoku", "Q871096-jr-kyushu")
        }
        self.assertEqual(names["Q861091-jr-shikoku"][-1], "池谷駅")
        self.assertEqual(len(names["Q861091-jr-shikoku"]), 7)
        self.assertEqual(sorted(names["Q871096-jr-kyushu"]), ["宮崎空港駅", "田吉駅"])

    def test_kyoto_shows_the_popular_names_over_the_official_lines(self) -> None:
        self.assertEqual(self.shown_lines("Q801046"), ["JR京都線", "奈良線", "嵯峨野線", "東海道新幹線", "琵琶湖線"])

    def test_maibara_keeps_the_jr_central_tokaido_line(self) -> None:
        self.assertIn("東海道本線", self.shown_lines("Q801158"))

    def test_the_osaka_loop_and_the_kinki_lines_carry_every_number(self) -> None:
        expected = {
            "Q1142127-jr-west": {f"JR-O{n:02d}" for n in range(1, 20)},
            "Q1151659-jr-west": {f"JR-Q{n:02d}" for n in range(17, 40) if n != 35},
            "Q1072835-jr-west": {f"JR-H{n:02d}" for n in range(41, 50)},
            "Q1067370-jr-west": {f"JR-F{n:02d}" for n in range(2, 16)},
            "Q1073011-jr-west": {f"JR-E{n:02d}" for n in range(1, 17)},
        }
        for line_id, numbers in expected.items():
            self.assertEqual(set(self.codes(line_id)), numbers, line_id)

    def test_numbered_lines_get_their_symbol(self) -> None:
        symbols = {
            key: self.lines[key]["symbol"] for key in ("Q1142127-jr-west", "Q693036-jr-east", "Q1193436-jr-west")
        }
        self.assertEqual(symbols, {"Q1142127-jr-west": "O", "Q693036-jr-east": "JY", "Q1193436-jr-west": None})

    def test_other_companies_lines_have_english_names_and_no_mlit_numbers(self) -> None:
        named = sum(1 for row in self.others if row["line_en"])
        self.assertGreaterEqual(named / len(self.others), 0.98)
        self.assertEqual([row["line_ja"] for row in self.others if "号線(" in row["line_ja"]], [])
        self.assertEqual([row for row in self.others if row["operator_ja"] == "東京都"], [])

    def test_every_number_from_an_official_map_reaches_its_station(self) -> None:
        missing = [
            entry["name_ja"]
            for entry in station_rules.load()["numbers"]
            if entry["station"] in self.stations
            and entry["number"] not in self.stations[entry["station"]]["station_numbers"]
        ]
        self.assertEqual(missing, [])

    def test_the_database_keeps_symbols_and_covered_stops(self) -> None:
        connection = sqlite3.connect(f"file:{DATABASE}?mode=ro", uri=True)
        try:
            symbol = connection.execute("SELECT symbol FROM line WHERE id = 'Q1142127-jr-west'").fetchone()
            covered = connection.execute("SELECT COUNT(*) FROM line_station WHERE covered_by IS NOT NULL").fetchone()
        finally:
            connection.close()
        self.assertEqual(symbol, ("O",))
        self.assertGreater(covered[0], 0)

    def test_every_open_station_shows_a_line(self) -> None:
        connection = sqlite3.connect(f"file:{DATABASE}?mode=ro", uri=True)
        try:
            found = line_checks.problems(connection), line_checks.without_line(connection)
        finally:
            connection.close()
        self.assertEqual(found, ([], []))

    def test_lines_known_by_their_own_official_id_are_shown(self) -> None:
        self.assertEqual(self.shown_lines("Q800894"), ["山手線"])
        self.assertEqual(self.shown_lines("Q1131139"), ["JRゆめ咲線"])
        self.assertEqual(self.shown_lines("Q855755"), ["学研都市線"])
        self.assertIn("山手線", self.shown_lines("Q801447"))

    def test_no_line_rule_names_a_line_that_is_gone(self) -> None:
        qids = {line["qid"] for line in self.lines.values()}
        self.assertEqual(sorted(set(line_rules.load().off_line) - qids), [])

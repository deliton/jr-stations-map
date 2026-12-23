import json
import re
import sqlite3
import unittest
from pathlib import Path

import build_db
import gallery
import line_rules
import lines
import missing
import refresh
import station_rules
import text_fix
import transfers
import wikidata

ROOT = Path(__file__).resolve().parents[3]
DATA = ROOT / "data"
DATABASE = ROOT / "JRStationsMap" / "Stations" / "jr-stations.sqlite"


def parsed(qid: str, name: str, part_of: str | None = None, lat: float = 35.0, lon: float = 135.0) -> dict:
    binding = {
        "s": {"value": wikidata.ENTITY_PREFIX + qid},
        "nameJa": {"value": name},
        "location": {"value": f"Point({lon} {lat})"},
    }
    if part_of:
        binding["partOf"] = {"value": wikidata.ENTITY_PREFIX + part_of}
    return wikidata.parse_station(binding, "jr-west")


def located(sid: str, name: str, lat: float, lon: float) -> dict:
    return {"id": sid, "name_ja": name, "lat": lat, "lon": lon, "parent_id": None, "status": "open"}


def on_line(sid: str, lon: float, name: str | None = None) -> dict:
    station = located(sid, name or f"{sid}駅", 35.0, lon)
    return {**station, "name_en": None, "operators": ["jr-west"]}


class StationItemNameTests(unittest.TestCase):
    def test_a_company_item_named_with_a_bare_jr_prefix_comes_under_its_station(self) -> None:
        part = parsed("Q124368197", "JR博多駅", "Q800875")
        whole = parsed("Q800875", "博多駅")
        parent = wikidata.as_parent(whole, {part["id"]: part})
        self.assertEqual((parent["id"], parent["operators"]), ("Q800875", ["jr-west"]))

    def test_a_company_item_named_with_its_company_in_brackets_comes_under_its_station(self) -> None:
        part = parsed("Q131581557", "山科駅 (JR西日本)", "Q1073287")
        self.assertIsNotNone(wikidata.as_parent(parsed("Q1073287", "山科駅"), {part["id"]: part}))

    def test_the_names_used_for_matching_drop_prefixes_brackets_and_small_ke(self) -> None:
        names = ["JR博多駅", "六地蔵駅 (JR)", "黄檗駅 (JR西日本)", "忍ヶ丘", "JR東日本品川駅", "JR"]
        self.assertEqual([transfers.match_name(n) for n in names], ["博多", "六地蔵", "黄檗", "忍ケ丘", "品川", "JR"])

    def test_an_n02_station_spelt_with_small_ke_matches_its_wikidata_station(self) -> None:
        stations = [{**on_line("Q855840", 135.645, "忍ケ丘駅"), "lat": 34.7456}]
        features = [{"operator": "jr-west", "name": "忍ヶ丘", "point": (34.7456, 135.645)}]
        _, _, absent = missing.split(features, stations)
        self.assertEqual(absent, [])

    def test_an_absent_station_is_looked_up_in_both_spellings(self) -> None:
        asked: list[str] = []

        def record(url: str, data: dict | None = None) -> dict:
            asked.append((data or {})["query"])
            return {"results": {"bindings": []}}

        missing.look_up([{"operator": "jr-west", "name": "忍ヶ丘", "point": (34.7, 135.6)}], set(), record)
        self.assertIn('"忍ケ丘駅"@ja', asked[0])
        self.assertIn('"忍ヶ丘駅"@ja', asked[0])


class OtherLineTests(unittest.TestCase):
    others = [
        {"operator": "大阪市高速電気軌道", "line": "1号線(御堂筋線)", "name": "梅田", "point": (34.7032, 135.4985)},
        {"operator": "大阪市高速電気軌道", "line": "2号線(谷町線)", "name": "東梅田", "point": (34.7020, 135.5000)},
        {"operator": "阪急電鉄", "line": "神戸線", "name": "大阪梅田", "point": (34.7050, 135.4980)},
        {"operator": "近畿日本鉄道", "line": "京都線", "name": "三山木", "point": (34.7900, 135.7700)},
        {"operator": "京阪電気鉄道", "line": "本線", "name": "梅田", "point": (35.5, 135.5)},
    ]
    stations = [located("Q801694", "大阪駅", 34.7025, 135.4959), located("Q855528", "JR三山木駅", 34.7905, 135.7705)]

    def test_without_interchanges_only_the_same_name_counts(self) -> None:
        rows = transfers.other_lines(self.stations, self.others)
        self.assertEqual([(r["station"], r["line_ja"]) for r in rows], [("Q855528", "京都線")])

    def test_wikidata_interchange_stations_bring_in_lines_of_other_names(self) -> None:
        interchanges = [
            {"station": "Q801694", "other": "Q20023054", "name_ja": "大阪メトロ梅田駅"},
            {"station": "Q801694", "other": "Q83600", "name_ja": "東梅田駅"},
            {"station": "Q801694", "other": "Q20023052", "name_ja": "大阪梅田駅"},
        ]
        rows = transfers.other_lines(self.stations, self.others, interchanges)
        osaka = sorted(r["line_ja"] for r in rows if r["station"] == "Q801694")
        self.assertEqual(osaka, ["1号線(御堂筋線)", "2号線(谷町線)", "神戸線"])


class LineRuleTests(unittest.TestCase):
    def test_a_line_whose_company_gives_it_no_colour_loses_the_wikidata_colour(self) -> None:
        rules = line_rules.Rules(no_official_color=frozenset({"Q1"}))
        self.assertIsNone(line_rules.colored({"qid": "Q1", "id": "Q1-x", "color": "FF0000"}, rules)["color"])

    def test_a_station_placed_off_a_line_is_left_out_and_its_neighbours_are_joined(self) -> None:
        stations = [on_line("A", 135.50), on_line("F", 135.49), on_line("B", 135.47)]
        item = {"id": "Q1", "name_ja": "東海道本線", "name_en": None, "color": None, "operators": ["jr-west"]}
        source = {
            "stations": stations,
            "codes": [],
            "adjacency": [{"station": a, "adjacent": b, "line": "Q1"} for a, b in (("A", "F"), ("F", "B"))],
            "station_lines": [],
            "line_items": [{**item, "types": []}],
        }
        found, _ = lines.derive(source, rules=line_rules.Rules(off_line={"Q1": frozenset({"F"})}))
        self.assertEqual([row["station"] for row in found[0]["stations"]], ["A", "B"])


class SharedNumberTests(unittest.TestCase):
    def test_a_station_and_its_company_items_share_their_station_numbers(self) -> None:
        empty = {"telegraph": [], "other": []}
        codes = {"C": {**empty, "number": ["JR-D06"]}, "P": {**empty, "number": ["JR-H41"]}}
        stations = {"P": {"parent_id": None}, "C": {"parent_id": "P"}, "X": {"parent_id": None}}
        shared = lines.shared_numbers(codes, stations)
        self.assertEqual((shared["P"]["number"], shared["C"]["number"]), (["JR-D06", "JR-H41"], ["JR-D06", "JR-H41"]))
        self.assertNotIn("X", shared)


class StationRuleTests(unittest.TestCase):
    def test_numbers_from_an_official_map_fill_only_what_wikidata_lacks(self) -> None:
        codes = [{"station": "Q1", "code": "JR-H 20", "line": None, "operator": None, "kind": None}]
        numbers = [
            {"station": "Q1", "number": "JR-H20"},
            {"station": "Q2", "number": "JR-H21"},
            {"station": "Q9", "number": "JR-H22"},
        ]
        result = station_rules.with_numbers(codes, numbers, {"Q1", "Q2"})
        self.assertEqual([(r["station"], r["code"]) for r in result], [("Q1", "JR-H 20"), ("Q2", "JR-H21")])

    def test_interchanges_the_company_lists_join_the_ones_from_wikidata(self) -> None:
        wikidata_rows = [{"station": "Q1", "other": "Q9", "name_ja": "東梅田駅"}]
        extra = [
            {"station": "Q1", "name_ja": "東梅田駅"},
            {"station": "Q1", "name_ja": "高速神戸駅"},
            {"station": "Q7", "name_ja": "どこか駅"},
        ]
        rows = station_rules.with_interchanges(wikidata_rows, extra, {"Q1"})
        self.assertEqual([(r["station"], r["name_ja"]) for r in rows], [("Q1", "高速神戸駅"), ("Q1", "東梅田駅")])

    def test_a_closure_announced_by_the_company_closes_a_station_wikidata_still_has_open(self) -> None:
        stations = [{"id": "Q1", "status": "open"}, {"id": "Q2", "status": "open"}, {"id": "Q3", "status": "merged"}]
        closed = [{"station": "Q1"}, {"station": "Q3"}]
        result = station_rules.with_closures(stations, closed)
        self.assertEqual([s["status"] for s in result], ["closed", "open", "merged"])

    def test_signal_stations_stay_out_of_the_database(self) -> None:
        signal = {"id": "Q1", "name_ja": "西新得信号場"}
        data = {
            "stations": [signal, {"id": "Q2", "name_ja": "新得駅"}],
            "photos": [{"owner_id": "Q1"}, {"owner_id": "Q2"}],
            "other_lines": [{"station": "Q1"}],
        }
        kept = build_db.passenger_stations(data)
        self.assertEqual([s["id"] for s in kept["stations"]], ["Q2"])
        self.assertEqual(kept["photos"], [{"owner_id": "Q2"}])
        self.assertEqual(kept["other_lines"], [])


class BundledDataTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.stations = {s["id"]: s for s in json.loads((DATA / "stations.json").read_text(encoding="utf-8"))}
        cls.lines = {line["id"]: line for line in json.loads((DATA / "lines.json").read_text(encoding="utf-8"))}
        cls.others = json.loads((DATA / "other_lines.json").read_text(encoding="utf-8"))
        cls.rules = station_rules.load()

    def shown(self) -> list[dict]:
        return [s for s in self.stations.values() if s["status"] == "open" and s["parent_id"] is None]

    def codes(self, line_id: str) -> list[str | None]:
        return [row["code"] for row in self.lines[line_id]["stations"] if row["branch"] is None]

    def test_hakata_yamashina_and_rokujizo_are_shown_once(self) -> None:
        names = [transfers.match_name(s["name_ja"]) for s in self.shown() if "jr-west" in s["operators"]]
        self.assertEqual([names.count(n) for n in ("博多", "山科", "六地蔵")], [1, 1, 1])

    def test_lines_numbered_on_the_official_maps_carry_every_number_in_order(self) -> None:
        expected = {
            "Q1073379-jr-west": [f"JR-H{n:02d}" for n in range(18, 42)],
            "Q3239120-jr-west": [f"JR-G{n:02d}" for n in range(47, 70)],
            "Q1157044-jr-west": [f"JR-D{n:02d}" for n in range(1, 22)],
            "wakamatsu-jr-kyushu": [f"JE{n:02d}" for n in range(1, 7)],
        }
        for line_id, numbers in expected.items():
            found = self.codes(line_id)
            self.assertEqual(sorted(found, key=str), numbers, line_id)

    def test_chikuho_line_sections_take_the_colours_jr_kyushu_gives_them(self) -> None:
        expected = {"wakamatsu": "0994DC", "Q5507634": "F9A70D", "Q124178776": "40BA4E", "Q872540": None}
        colours = {key: self.lines.get(f"{key}-jr-kyushu", {}).get("color", "absent") for key in expected}
        self.assertEqual(colours, expected)

    def test_stations_the_company_closed_are_not_shown(self) -> None:
        closed = {entry["station"] for entry in self.rules["closed"]}
        self.assertEqual(sorted(s["id"] for s in self.shown() if s["id"] in closed), [])

    def test_osaka_sannomiya_sapporo_and_kobe_list_their_other_companies(self) -> None:
        with_others = {row["station"] for row in self.others}
        self.assertEqual({"Q801694", "Q14616729", "Q801404", "Q1072984"} - with_others, set())

    def test_places_hang_only_on_shown_stations(self) -> None:
        links = json.loads((DATA / "station_places.json").read_text(encoding="utf-8"))
        used = {row["station_id"] for row in links} | {row["via_station_id"] for row in links if row["via_station_id"]}
        hidden = sorted(self.stations[sid]["name_ja"] for sid in used if not refresh.is_shown(self.stations[sid]))
        self.assertEqual(hidden, [])

    def test_no_place_shows_a_theme_park_miniature(self) -> None:
        photos = json.loads((DATA / "place_photos.json").read_text(encoding="utf-8"))
        places = json.loads((DATA / "places.json").read_text(encoding="utf-8"))
        parks = {place["id"] for place in places if gallery.is_theme_park(place)}
        found = [(row["owner_id"], row["file"]) for row in photos if re.search(gallery.MINIATURES, row["file"])]
        self.assertEqual([row for row in found if row[0] not in parks], [])
        self.assertEqual(parks, {"Q30934192"})

    def test_every_timeline_event_has_an_english_text(self) -> None:
        untranslated = []
        for path in sorted((DATA / "text").glob("*/*.json")):
            record = json.loads(path.read_text(encoding="utf-8"))
            events = record.get("timeline") or [] if record["status"] == "ai" else []
            untranslated += [(path.stem, event["year"]) for event in events if not event["en"]]
        self.assertEqual(untranslated, [])

    def test_every_text_correction_reached_its_file(self) -> None:
        for correction in text_fix.load(DATA / "text" / "corrections.json"):
            record = json.loads(
                next((DATA / "text").glob(f"*/{correction['target']}.json")).read_text(encoding="utf-8")
            )
            self.assertIn(correction["id"], record["corrected"])

    def test_every_english_text_written_by_hand_reached_its_file(self) -> None:
        english = text_fix.load_english(DATA / "text" / "english.json")
        stale = []
        for path in sorted((DATA / "text").glob("*/*.json")):
            if path.stem in english:
                record = json.loads(path.read_text(encoding="utf-8"))
                stale += [path.stem] if text_fix.translate(record, english) else []
        self.assertEqual(stale, [])

    def test_every_story_text_in_a_shown_file_has_its_english(self) -> None:
        untranslated = []
        for path in sorted((DATA / "text").glob("*/*.json")):
            record = json.loads(path.read_text(encoding="utf-8"))
            if record["status"] == "ai":
                untranslated += [
                    (path.stem, kind) for kind, item in text_fix.translatable(record) if not item.get("en")
                ]
        self.assertEqual(untranslated, [])

    def test_the_database_holds_no_signal_station(self) -> None:
        connection = sqlite3.connect(f"file:{DATABASE}?mode=ro", uri=True)
        try:
            names = [row[0] for row in connection.execute("SELECT name_ja FROM station")]
        finally:
            connection.close()
        self.assertEqual([n for n in names if line_rules.is_signal({"name_ja": n})], [])

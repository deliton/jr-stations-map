import io
import json
import sqlite3
import unittest
import urllib.error
import zipfile
from pathlib import Path
from unittest import mock

import build_db
import lines
import missing
import n03
import refresh
import service
import transfers
import wikidata

ROOT = Path(__file__).resolve().parents[3]
DATA = ROOT / "data"
DATABASE = ROOT / "JRStationsMap" / "Stations" / "jr-stations.sqlite"
JR = {"Q502125"}
KINTETSU = "Q1531085"


def binding(qid: str, name: str, lat: float, lon: float, run_by: str | None = None, closed: bool = False) -> dict:
    row = {
        "s": {"value": wikidata.ENTITY_PREFIX + qid},
        "nameJa": {"value": name},
        "location": {"value": f"Point({lon} {lat})"},
    }
    if run_by:
        row["runBy"] = {"value": wikidata.ENTITY_PREFIX + run_by}
    if closed:
        row["closedOn"] = {"value": "1969-11-01T00:00:00Z"}
    return row


def answering(bindings: list[dict]):
    def request(url: str, data: dict | None = None) -> dict:
        return {"results": {"bindings": bindings}}

    return request


def station(sid: str, name: str, lat: float, lon: float, status: str = "open") -> dict:
    return {"id": sid, "name_ja": name, "lat": lat, "lon": lon, "operators": ["jr-west"], "status": status}


class StationNameTests(unittest.TestCase):
    def test_a_bracketed_qualifier_is_not_part_of_the_station_name(self) -> None:
        names = {
            "黄檗駅 (JR西日本)": "黄檗駅",
            "新富士駅 (北海道)": "新富士駅",
            "JR三山木駅": "JR三山木駅",
        }
        for label, expected in names.items():
            self.assertEqual(wikidata.parse_station(binding("Q1", label, 35.0, 135.0), "")["name_ja"], expected)
        english = {**binding("Q1", "黄檗駅", 35.0, 135.0), "nameEn": {"value": "Ōbaku Station (JR West)"}}
        self.assertEqual(wikidata.parse_station(english, "")["name_en"], "Ōbaku Station")

    def test_n02_and_wikidata_spellings_of_hida_and_shimogion_match(self) -> None:
        self.assertEqual(transfers.match_name("飛騨古川"), transfers.match_name("飛驒古川駅"))
        self.assertEqual(transfers.match_name("下祗園"), transfers.match_name("下祇園駅"))


class MissingStationTests(unittest.TestCase):
    def test_a_closed_station_of_the_same_name_does_not_stand_for_an_open_n02_station(self) -> None:
        stations = [station("Q11547495", "比良駅", 35.2199, 135.9439, "closed")]
        features = [{"operator": "jr-west", "name": "比良", "point": (35.22, 135.9444)}]
        _, _, absent = missing.split(features, stations)
        self.assertEqual([f["name"] for f in absent], ["比良"])

    def test_a_second_station_of_the_same_name_elsewhere_is_looked_up(self) -> None:
        stations = [station("Q5357682", "下松駅", 34.0087, 131.8681)]
        features = [
            {"operator": "jr-west", "name": "下松", "point": (34.0087, 131.8681)},
            {"operator": "jr-west", "name": "下松", "point": (34.4575, 135.3969)},
        ]
        _, moved, absent = missing.split(features, stations)
        self.assertEqual(([f["point"] for f in absent], moved), ([(34.4575, 135.3969)], {}))

    def test_an_item_wikidata_gives_only_another_operator_is_taken_where_n02_has_jr(self) -> None:
        bindings = [binding("Q3615447", "吉野口駅", 34.4206, 135.751, run_by=KINTETSU)]
        absent = [{"operator": "jr-west", "name": "吉野口", "point": (34.4207, 135.7511)}]
        found = missing.look_up(absent, JR, answering(bindings))
        self.assertEqual([(s["id"], s["operators"]) for s in found], [("Q3615447", ["jr-west"])])
        self.assertNotIn("others_only", found[0])

    def test_an_open_item_wins_over_a_closed_one_and_an_unclaimed_one_over_another_companys(self) -> None:
        bindings = [
            binding("Q11547495", "比良駅", 35.2199, 135.9439, closed=True),
            binding("Q5365241", "比良駅", 35.22, 135.9444),
            binding("Q1", "彦根駅", 35.2716, 136.2614, run_by=KINTETSU),
            binding("Q2", "彦根駅", 35.2730, 136.2630),
        ]
        absent = [
            {"operator": "jr-west", "name": "比良", "point": (35.2199, 135.9439)},
            {"operator": "jr-west", "name": "彦根", "point": (35.2716, 136.2614)},
        ]
        found = missing.look_up(absent, JR, answering(bindings))
        self.assertEqual(sorted(s["id"] for s in found), ["Q2", "Q5365241"])


class ServiceTests(unittest.TestCase):
    features = [{"operator": "jr-east", "name": "水沢", "point": (39.1446, 141.1386)}]
    stations = [
        {**station("Q899669", "水沢駅", 39.1446, 141.1386), "operators": ["jr-east"]},
        {**station("Q11658858", "隅田川駅", 35.7389, 139.8006), "operators": ["jr-east"]},
        {**station("Q8190872", "盛駅", 39.0601, 141.7186), "operators": ["jr-east"]},
        {**station("Q5753650", "東小倉駅", 33.8885, 130.8925), "operators": ["jr-kyushu"]},
    ]
    kinds = [
        {"s": {"value": wikidata.ENTITY_PREFIX + "Q11658858"}, "goods": {"value": "1"}},
        {"s": {"value": wikidata.ENTITY_PREFIX + "Q8190872"}, "bus": {"value": "1"}},
        {"s": {"value": wikidata.ENTITY_PREFIX + "Q5753650"}, "freight": {"value": "1"}},
    ]

    def test_stations_n02_does_not_list_are_asked_about_and_marked_freight_or_brt(self) -> None:
        asked: list[str] = []

        def request(url: str, data: dict | None = None) -> dict:
            asked.append((data or {})["query"])
            return {"results": {"bindings": self.kinds}}

        marked = service.mark(self.stations, self.features, request)
        self.assertEqual([s["service"] for s in marked], ["passenger", "freight", "brt", "freight"])
        self.assertNotIn("wd:Q899669", asked[0])
        self.assertIn("wd:Q55493", asked[0])
        self.assertEqual(service.mark(self.stations, [], request)[1]["service"], "passenger")
        self.assertEqual(len(asked), 1)

    def test_freight_and_brt_stations_are_not_shown_built_or_put_on_a_line(self) -> None:
        freight = {**station("F", "貨物駅", 35.0, 135.49), "parent_id": None, "service": "freight"}
        self.assertFalse(refresh.is_shown(freight))
        data = {"stations": [freight, {"id": "B", "name_ja": "B駅"}], "photos": [{"owner_id": "F"}], "other_lines": []}
        self.assertEqual([s["id"] for s in build_db.passenger_stations(data)["stations"]], ["B"])
        on_line = [
            {**station("A", "A駅", 35.0, 135.50), "name_en": None, "parent_id": None},
            {**freight, "name_en": None},
            {**station("B", "B駅", 35.0, 135.47), "name_en": None, "parent_id": None},
        ]
        item = {"id": "Q1", "name_ja": "常磐線", "name_en": None, "color": None, "operators": ["jr-west"], "types": []}
        source = {
            "stations": on_line,
            "codes": [],
            "adjacency": [{"station": a, "adjacent": b, "line": "Q1"} for a, b in (("A", "F"), ("F", "B"))],
            "station_lines": [],
            "line_items": [item],
        }
        found, _ = lines.derive(source)
        self.assertEqual([row["station"] for row in found[0]["stations"]], ["A", "B"])


class ParentChainTests(unittest.TestCase):
    def test_a_company_item_two_levels_down_is_shown_as_the_top_station(self) -> None:
        stations = {
            "Q49381": {"parent_id": None},
            "Q110799384": {"parent_id": "Q49381"},
            "Q104403382": {"parent_id": "Q110799384"},
            "Q578691": {"parent_id": None},
        }
        rows = [
            {"station": "Q578691", "branch": None, "seq": 1, "code": None},
            {"station": "Q104403382", "branch": None, "seq": 2, "code": None},
            {"station": "Q49381", "branch": "Q578691", "seq": 3, "code": None},
        ]
        line = {"stations": rows, "sections": []}
        moved = lines.under_parents([line], stations, set(stations))[0]["stations"]
        self.assertEqual([(r["station"], r["branch"]) for r in moved], [("Q578691", None), ("Q49381", None)])


def archive(features: list[dict]) -> bytes:
    buffer = io.BytesIO()
    with zipfile.ZipFile(buffer, "w") as content:
        content.writestr("N03-20270101_26.geojson", json.dumps({"features": features}))
    return buffer.getvalue()


def square(properties: dict, west: float, south: float, size: float, hole: float = 0.0) -> dict:
    rings = [[[west, south], [west + size, south], [west + size, south + size], [west, south + size], [west, south]]]
    if hole:
        middle_w, middle_s = west + size / 2 - hole / 2, south + size / 2 - hole / 2
        rings.append(
            [
                [middle_w, middle_s],
                [middle_w + hole, middle_s],
                [middle_w + hole, middle_s + hole],
                [middle_w, middle_s + hole],
                [middle_w, middle_s],
            ]
        )
    return {"properties": properties, "geometry": {"type": "Polygon", "coordinates": rings}}


SHIMOGYO = {"N03_001": "京都府", "N03_004": "京都市", "N03_005": "下京区", "N03_007": "26106"}
MUKO = {"N03_001": "京都府", "N03_004": "向日市", "N03_007": "26208"}
UNASSIGNED = {"N03_001": "京都府", "N03_004": "所属未定地", "N03_007": "26000"}


class AreaTests(unittest.TestCase):
    def test_stations_take_the_municipality_they_stand_in(self) -> None:
        content = archive(
            [
                square(UNASSIGNED, 135.0, 34.0, 2.0),
                square(SHIMOGYO, 135.7, 34.9, 0.2, hole=0.02),
                square(MUKO, 135.68, 34.93, 0.02),
            ]
        )
        points = {"kyoto": (34.98, 135.75), "muko": (34.94, 135.69), "sea": (34.905, 135.905), "far": (36.0, 140.0)}
        rows = {row["station"]: row for row in n03.locate(points, iter([content]))}
        self.assertEqual(sorted(rows), ["kyoto", "muko", "sea"])
        self.assertEqual((rows["kyoto"]["municipality_ja"], rows["kyoto"]["ward_ja"]), ("京都市", "下京区"))
        self.assertEqual(rows["muko"]["code"], "26208")
        self.assertEqual(rows["sea"]["code"], "26106")

    def test_a_ward_is_named_with_its_city_and_names_in_english_come_by_municipality_code(self) -> None:
        names = n03.parse_names(
            [
                {"code": {"value": "260002"}, "ja": {"value": "京都府"}, "en": {"value": "Kyoto Prefecture"}},
                {"code": {"value": "261009"}, "ja": {"value": "京都市"}, "en": {"value": "Kyoto"}},
                {"code": {"value": "261068"}, "ja": {"value": "下京区"}, "en": {"value": "Shimogyō-ku"}},
                {"code": {"value": "131016"}, "ja": {"value": "千代田区"}, "en": {"value": "Chiyoda"}},
                {"code": {"value": "x"}, "ja": {"value": "壊れた"}},
            ]
        )
        kyoto = n03.place(n03.area(SHIMOGYO), names)
        self.assertEqual(
            kyoto,
            {
                "prefecture_ja": "京都府",
                "prefecture_en": "Kyoto Prefecture",
                "city_ja": "京都市下京区",
                "city_en": "Shimogyō-ku, Kyoto",
            },
        )
        tokyo = n03.area({"N03_001": "東京都", "N03_004": "千代田区", "N03_007": "13101"})
        self.assertEqual(n03.place(tokyo, names)["city_en"], "Chiyoda")
        self.assertEqual(n03.place(n03.area(MUKO), names)["city_en"], None)
        self.assertIsNone(n03.area(UNASSIGNED))

    def test_the_time_spent_placing_stations_is_reported(self) -> None:
        ticks = iter([10.0, 52.4])
        with mock.patch("sys.stdout", new=io.StringIO()) as out:
            rows = refresh.timed(lambda points: [{"station": "a"}], lambda: next(ticks))(
                {"a": (0.0, 0.0), "b": (1.0, 1.0)}
            )
        self.assertEqual(rows, [{"station": "a"}])
        self.assertEqual(out.getvalue(), "::notice title=MLIT N03::1 of 2 stations placed in 42 s\n")

    def test_the_newest_edition_is_found_one_prefecture_at_a_time(self) -> None:
        asked: list[str] = []

        def get(url: str) -> bytes:
            asked.append(url)
            if "N03-2027" in url:
                raise urllib.error.HTTPError(url, 404, "Not Found", None, None)
            return url.encode()

        areas = n03.Areas(2027, get)
        self.assertEqual(areas.name, "N03-2026")
        self.assertEqual(asked[-1], "https://nlftp.mlit.go.jp/ksj/gml/data/N03/N03-2026/N03-20260101_01_GML.zip")
        self.assertEqual(len(list(areas.archives())), 47)
        downloads = len(asked)
        self.assertEqual(len(list(areas.archives())), 47)
        self.assertEqual(len(asked), downloads)


class BundledStationTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.stations = {s["id"]: s for s in json.loads((DATA / "stations.json").read_text(encoding="utf-8"))}
        cls.lines = {line["id"]: line for line in json.loads((DATA / "lines.json").read_text(encoding="utf-8"))}

    def test_stations_n02_lists_and_wikidata_ties_to_other_companies_are_shown(self) -> None:
        expected = {
            "Q871612": "豊岡駅",
            "Q872075": "大曽根駅",
            "Q373353": "喜多山駅",
            "Q898952": "八多喜駅",
            "Q5360365": "東中津駅",
            "Q7497128": "新水前寺駅",
            "Q5640348": "計石駅",
            "Q3615447": "吉野口駅",
            "Q522214": "下松駅",
            "Q5365241": "比良駅",
        }
        shown = {sid: s["name_ja"] for sid, s in self.stations.items() if sid in expected and refresh.is_shown(s)}
        self.assertEqual(shown, expected)

    def test_no_freight_or_brt_only_station_is_shown(self) -> None:
        hidden = ["Q5355904", "Q11636389", "Q11262877", "Q11658858", "Q5753650", "Q8190872"]
        self.assertEqual([sid for sid in hidden if refresh.is_shown(self.stations[sid])], [])

    def test_no_shown_name_carries_a_bracketed_qualifier(self) -> None:
        shown = [s["name_ja"] for s in self.stations.values() if refresh.is_shown(s)]
        self.assertEqual([name for name in shown if transfers.QUALIFIER.search(name)], [])

    def test_the_tokaido_shinkansen_runs_through_nagoya_station_itself(self) -> None:
        rows = self.lines["Q660895-jr-central"]["stations"]
        main = [self.stations[row["station"]]["name_ja"] for row in rows if row["branch"] is None]
        self.assertEqual(main[11:14], ["三河安城駅", "名古屋駅", "岐阜羽島駅"])
        self.assertEqual([row for row in rows if row["branch"] is not None], [])

    def test_cities_are_municipalities_and_every_shown_station_has_a_prefecture(self) -> None:
        cities = {sid: self.stations[sid]["city_ja"] for sid in ("Q801694", "Q800875", "Q801438", "Q80420")}
        self.assertEqual(
            cities, {"Q801694": "大阪市北区", "Q800875": "福岡市博多区", "Q801438": "大阪市淀川区", "Q80420": "大田区"}
        )
        shown = [s for s in self.stations.values() if refresh.is_shown(s)]
        self.assertEqual([s["name_ja"] for s in shown if not s["prefecture_ja"] or not s["city_ja"]], [])

    def test_the_database_holds_no_freight_station(self) -> None:
        connection = sqlite3.connect(f"file:{DATABASE}?mode=ro", uri=True)
        try:
            found = connection.execute("SELECT id FROM station WHERE id IN ('Q5355904', 'Q11658858')").fetchall()
        finally:
            connection.close()
        self.assertEqual(found, [])

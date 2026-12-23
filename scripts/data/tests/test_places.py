import json
import sqlite3
import tempfile
import unittest
from pathlib import Path
from unittest import mock

import nearby
import osm
import place_rules
import places
import refresh

from tests import fixtures, place_fixtures


def spot(
    identifier: str, point: tuple[float, float], sitelinks: int = 1, tier: int = 0, **fields: str | bool | None
) -> dict:
    return {
        "id": identifier,
        "lat": point[0],
        "lon": point[1],
        "sitelinks": sitelinks,
        "heritage": fields.get("heritage"),
        "category": fields.get("category", "temple"),
        "tier": tier,
        "qid": fields.get("qid"),
        "close_only": fields.get("close_only", False),
    }


def line(stations: list[tuple[str, str | None]]) -> dict:
    return {"stations": [{"station": s, "seq": seq, "branch": branch} for seq, (s, branch) in enumerate(stations, 1)]}


class PlaceSourceTests(unittest.TestCase):
    def setUp(self) -> None:
        self.new = refresh.collect(
            fixtures.SECTIONS, fixtures.OTHER_STATIONS, request=fixtures.fake_request, locate=fixtures.locate
        )
        self.places = {place["id"]: place for place in self.new["places"]}

    def test_class_with_most_sitelinks_wins_a_shared_label(self) -> None:
        classes = places.resolve_classes(place_fixtures.class_bindings(), ["museum"])
        self.assertEqual(classes, {"museum": place_fixtures.CLASS_QIDS["museum"]})

    def test_missing_class_label_stops_the_refresh(self) -> None:
        with self.assertRaisesRegex(places.PlacesError, "observation deck"):
            places.resolve_classes([], ["observation deck"])

    def test_category_with_no_places_stops_the_refresh(self) -> None:
        def empty_places(url: str, data: dict[str, str] | None = None) -> dict:
            if "hint:Query hint:optimizer" in (data or {}).get("query", ""):
                return {"results": {"bindings": []}}
            return fixtures.fake_request(url, data)

        with self.assertRaisesRegex(places.PlacesError, "no temple places"):
            places.fetch(empty_places)

    def test_food_leaves_out_inns_and_chains(self) -> None:
        query = places.places_query(["Q1"], {"world_heritage": ["Q2"], "national_treasure": ["Q3"]}, ["Q4", "Q5"])
        self.assertIn("FILTER NOT EXISTS { VALUES ?excluded { wd:Q4 wd:Q5 } ?class wdt:P279* ?excluded }", query)
        self.assertNotIn("?excluded", places.places_query(["Q1"], {"world_heritage": [], "national_treasure": []}, []))

    def test_only_a_whole_world_heritage_site_passes_its_mark_to_its_parts(self) -> None:
        query = places.places_query(["Q1"], {"world_heritage": ["Q2", "Q3"], "national_treasure": ["Q4"]}, [])
        self.assertIn("?p wdt:P361/wdt:P1435 ?world . FILTER(?world IN (wd:Q2))", query)
        self.assertIn("?p wdt:P1435 ?treasure . FILTER(?treasure IN (wd:Q4))", query)
        self.assertNotIn("?p wdt:P361/wdt:P1435 ?treasure", query)

    def test_only_places_near_a_shown_station_are_kept(self) -> None:
        self.assertEqual(
            sorted(self.places),
            ["Q70001", "Q70002", "Q70003", "Q70004", "Q70006", "Q70009", "Q70010", "osm:node/503", "osm:way/501"],
        )

    def test_place_in_two_categories_keeps_the_first(self) -> None:
        self.assertEqual(self.places["Q70001"]["category"], "temple")
        self.assertEqual(self.places["Q70004"]["category"], "shrine")
        self.assertEqual(self.places["Q70002"]["category"], "view")

    def test_place_fields_come_from_wikidata(self) -> None:
        toji = self.places["Q70001"]
        self.assertEqual(toji["founded"], "796")
        self.assertEqual(toji["heritage"], "world_heritage")
        self.assertEqual(toji["name_formal_ja"], "教王護国寺")
        self.assertEqual((toji["city_ja"], toji["city_en"]), ("京都市南区", "Minami-ku, Kyoto"))
        self.assertEqual(self.places["Q70003"]["heritage"], "national_treasure")
        self.assertIsNone(self.places["Q70004"]["heritage"])
        self.assertEqual(self.places["Q70002"]["height_m"], 131.0)
        self.assertIsNone(self.places["Q70006"]["name_formal_ja"])
        self.assertNotIn("sitelinks", toji)

    def test_place_photo_keeps_its_credit(self) -> None:
        self.assertEqual(
            [(p["owner_id"], p["file"], p["author"], p["license"]) for p in self.new["place_photos"]],
            [("Q70001", "To-ji pagoda.jpg", "Example Author", "CC BY-SA 4.0")],
        )

    def test_station_lists_walks_by_distance_then_rides(self) -> None:
        kyoto = [row for row in self.new["station_places"] if row["station_id"] == "Q801551"]
        self.assertEqual(
            [(r["place_id"], r["walk_min"], r["via_station_id"], r["stops"], r["rank"]) for r in kyoto],
            [
                ("Q70009", 1, None, None, 1),
                ("osm:way/501", 1, None, None, 2),
                ("Q70006", 1, None, None, 3),
                ("osm:node/503", 3, None, None, 4),
                ("Q70002", 4, None, None, 5),
                ("Q70001", 18, None, None, 6),
                ("Q70010", 20, None, None, 7),
                ("Q70003", 3, "Q8", 2, 8),
            ],
        )

    def test_small_places_are_not_offered_a_ride_away(self) -> None:
        rides = {(r["station_id"], r["place_id"]) for r in self.new["station_places"] if r["stops"]}
        self.assertNotIn(("Q801551", "Q70004"), rides)
        self.assertIn(("Q7", "Q70002"), rides)

    def test_coverage_counts_stations_with_places(self) -> None:
        self.assertEqual(self.new["coverage"]["jr-west"]["shown_with_places"], 3)

    def test_coverage_counts_stations_with_food_and_views_on_foot(self) -> None:
        west = self.new["coverage"]["jr-west"]
        self.assertEqual((west["shown_with_food_walk"], west["shown_with_view_walk"]), (1, 1))

    def test_a_group_of_buildings_holding_another_place_is_left_out(self) -> None:
        self.assertNotIn("Q70008", self.places)
        self.assertIn("Q70009", self.places)

    def test_schools_and_sets_of_temples_are_left_out(self) -> None:
        groups = {"groupings": ["Q11", "Q12"], "structures": "Q13"}
        query = places.places_query(["Q1"], {"world_heritage": [], "national_treasure": []}, [], groups)
        self.assertIn("FILTER NOT EXISTS { ?p wdt:P31 ?grouping . FILTER(?grouping IN (wd:Q11, wd:Q12)) }", query)
        self.assertIn("OPTIONAL { ?p wdt:P31 wd:Q13 . { ?p wdt:P527 ?part } UNION { ?part wdt:P361 ?p } }", query)

    def test_official_website_comes_from_wikidata(self) -> None:
        self.assertEqual(self.places["Q70001"]["website"], "https://toji.or.jp/")
        self.assertIsNone(self.places["Q70002"]["website"])


class OsmPlaceTests(unittest.TestCase):
    def setUp(self) -> None:
        new = refresh.collect(fixtures.SECTIONS, fixtures.OTHER_STATIONS, request=fixtures.fake_request)
        self.places = {place["id"]: place for place in new["places"]}

    def test_food_court_comes_from_openstreetmap(self) -> None:
        alley = self.places["osm:way/501"]
        self.assertEqual(
            (alley["category"], alley["name_ja"], alley["name_en"], alley["source"], alley["osm_id"]),
            ("food", "京都拉麺小路", "Kyoto Ramen Koji", "openstreetmap", "way/501"),
        )
        self.assertEqual(alley["website"], "https://www.kyoto-ramen-koji.com/")
        self.assertEqual(alley["name_kana"], "きょうとらーめんこうじ")
        self.assertEqual((alley["lat"], alley["lon"]), (34.98535, 135.75855))

    def test_a_place_wikidata_already_has_is_not_added_twice(self) -> None:
        self.assertNotIn("osm:node/502", self.places)
        self.assertNotIn("osm:node/506", self.places)

    def test_viewpoints_without_a_real_name_are_left_out(self) -> None:
        self.assertNotIn("osm:node/504", self.places)
        self.assertNotIn("osm:node/505", self.places)

    def test_only_web_addresses_are_kept_as_website(self) -> None:
        self.assertIsNone(self.places["osm:node/503"]["website"])
        self.assertEqual(osm.web_address("https://a.example/; https://b.example/"), "https://a.example/")

    def test_only_commons_files_become_photos(self) -> None:
        self.assertIsNone(osm.photo({"wikimedia_commons": "Category:Kamo River"}))
        self.assertEqual(osm.photo({"wikimedia_commons": "File:Kamo.jpg"}), "Kamo.jpg")

    def test_tower_height_is_read_from_the_height_tag(self) -> None:
        self.assertEqual(osm.height({"height": "131 m"}), 131.0)
        self.assertIsNone(osm.height({"height": "tall"}))

    def test_query_asks_for_named_viewpoints_and_towers(self) -> None:
        query = osm.overpass_query("view", (34.5, 135.4, 38.6, 139.0))
        self.assertIn('nwr["tourism"="viewpoint"]["name"](area.japan)(34.5,135.4,38.6,139.0);', query)
        self.assertIn(
            'nwr["man_made"="tower"]["tower:type"="observation"]["name"](area.japan)(34.5,135.4,38.6,139.0);', query
        )
        self.assertIn("out center tags;", query)

    def test_restaurants_need_a_wikidata_item(self) -> None:
        self.assertIn('["name"]["wikidata"](area.japan)(1,2,3,4);', osm.overpass_query("food", (1, 2, 3, 4)))

    def test_category_with_no_places_stops_the_refresh(self) -> None:
        with self.assertRaisesRegex(osm.OsmError, "no food places"):
            osm.fetch_category("food", lambda url, data=None: {"elements": []})


class OsmFilterTests(unittest.TestCase):
    def element(self, identifier: int, **tags: str) -> dict:
        return {"type": "node", "id": identifier, "lat": 35.0, "lon": 135.0, "tags": tags}

    def kept(self, category: str, *elements: dict) -> list[str]:
        found = osm.fetch_category(category, lambda url, data=None: {"elements": list(elements)})
        return [place["name_ja"] for place in found]

    def test_chains_are_not_food_places(self) -> None:
        kept = self.kept(
            "food",
            self.element(1, amenity="cafe", name="タリーズコーヒー", wikidata="Q1"),
            self.element(2, amenity="cafe", name="タリーズコーヒー", wikidata="Q1"),
            self.element(3, amenity="fast_food", name="一蘭", wikidata="Q2", brand="一蘭"),
            self.element(4, amenity="restaurant", name="煉瓦亭", wikidata="Q3"),
        )
        self.assertEqual(kept, ["煉瓦亭"])

    def test_malls_and_wholesale_markets_are_not_food_places(self) -> None:
        kept = self.kept(
            "food",
            self.element(1, amenity="marketplace", name="AMU PLAZA"),
            self.element(2, amenity="marketplace", name="明石卸売市場"),
            self.element(3, amenity="marketplace", name="いきいき畑直売所"),
            self.element(7, amenity="marketplace", name="みやぎ総合家畜市場"),
            self.element(8, amenity="marketplace", name="池袋木材市場"),
            self.element(4, amenity="marketplace", name="近江町市場"),
            self.element(5, amenity="food_court", name="Food Court"),
            self.element(6, amenity="food_court", name="新梅田食堂街"),
        )
        self.assertEqual(kept, ["近江町市場", "新梅田食堂街"])

    def test_only_real_viewpoints_are_kept(self) -> None:
        kept = self.kept(
            "view",
            self.element(1, tourism="viewpoint", name="しだれ柳"),
            self.element(2, tourism="viewpoint", name="曲がり角"),
            self.element(3, man_made="tower", **{"tower:type": "observation"}, name="火の見櫓"),
            self.element(4, tourism="viewpoint", name="城山展望台"),
            self.element(5, tourism="viewpoint", name="雲場池", wikidata="Q4"),
            self.element(6, man_made="tower", **{"tower:type": "observation"}, name="海峡ゆめタワー"),
        )
        self.assertEqual(kept, ["城山展望台", "雲場池", "海峡ゆめタワー"])

    def test_two_decks_of_one_tower_are_one_place(self) -> None:
        room = osm.parse_element(self.element(1, tourism="viewpoint", name="JRタワー展望室T38"), "view")
        deck = osm.parse_element(self.element(2, tourism="viewpoint", name="JRタワー展望台 T38"), "view")
        north = osm.parse_element(self.element(3, tourism="viewpoint", name="東京都庁展望室 北"), "view")
        south = osm.parse_element(self.element(4, tourism="viewpoint", name="東京都庁展望室 南"), "view")
        merged = osm.merge([], [room, deck, north, south])
        self.assertEqual([place["osm_id"] for place in merged], ["node/1", "node/3", "node/4"])


class OverpassTests(unittest.TestCase):
    def test_a_second_server_answers_when_the_first_fails(self) -> None:
        asked: list[str] = []

        def request(url: str, data: dict[str, str] | None = None) -> dict:
            asked.append(url)
            if url == osm.OVERPASS_URLS[0]:
                raise TimeoutError("busy")
            return {"elements": [place_fixtures.RAMEN_ALLEY]}

        found = osm.fetch_category("food", request)
        self.assertEqual(asked, list(osm.OVERPASS_URLS) * len(osm.REGIONS))
        self.assertEqual([place["id"] for place in found], ["osm:way/501"])

    def test_refresh_stops_when_no_server_answers(self) -> None:
        def request(url: str, data: dict[str, str] | None = None) -> dict:
            raise ConnectionResetError("reset")

        with mock.patch.object(osm, "pause") as pause, self.assertRaises(osm.OsmError) as stopped:
            osm.fetch_category("view", request)
        self.assertIn("no Overpass server answered the view query", str(stopped.exception))
        self.assertEqual([call.args[0] for call in pause.call_args_list], list(osm.ROUND_WAITS))

    def test_a_query_that_timed_out_counts_as_a_failure(self) -> None:
        asked: list[str] = []
        timed_out = {"remark": 'runtime error: Query timed out in "query" at line 3 after 301 seconds.', "elements": []}

        def request(url: str, data: dict[str, str] | None = None) -> dict:
            asked.append(url)
            return timed_out if url == osm.OVERPASS_URLS[0] else {"elements": [place_fixtures.RAMEN_ALLEY]}

        found = osm.fetch_category("food", request)
        self.assertEqual(asked[:2], list(osm.OVERPASS_URLS))
        self.assertEqual([place["id"] for place in found], ["osm:way/501"])

    def test_refresh_stops_when_every_server_times_out(self) -> None:
        timed_out = {"remark": "runtime error: Query timed out", "elements": []}
        with mock.patch.object(osm, "pause"), self.assertRaisesRegex(osm.OsmError, "Query timed out"):
            osm.fetch_category("food", lambda url, data=None: timed_out)

    def test_a_region_that_fails_everywhere_is_asked_again_after_a_wait(self) -> None:
        answers = [ConnectionResetError("502"), ValueError("not json"), {"elements": [place_fixtures.RAMEN_ALLEY]}]

        def request(url: str, data: dict[str, str] | None = None) -> dict:
            answer = answers.pop(0) if answers else {"elements": [place_fixtures.RAMEN_ALLEY]}
            if isinstance(answer, Exception):
                raise answer
            return answer

        with mock.patch.object(osm, "pause") as pause:
            found = osm.fetch_category("food", request)
        self.assertEqual([place["id"] for place in found], ["osm:way/501"])
        self.assertEqual([call.args[0] for call in pause.call_args_list], [osm.ROUND_WAITS[0]])

    def test_a_remark_that_is_not_an_error_is_an_answer(self) -> None:
        self.assertIsNone(osm.runtime_error({"remark": "The data included in this document is from OSM"}))

    def test_japan_is_asked_region_by_region(self) -> None:
        queries: list[str] = []

        def request(url: str, data: dict[str, str] | None = None) -> dict:
            queries.append(data["data"])
            return {"elements": [place_fixtures.RAMEN_ALLEY]}

        found = osm.fetch_category("food", request)
        self.assertEqual(len(queries), len(osm.REGIONS))
        self.assertEqual([place["id"] for place in found], ["osm:way/501"])

    def test_an_object_in_two_regions_is_not_a_chain(self) -> None:
        cafe = {
            "type": "node",
            "id": 7,
            "lat": 35.0,
            "lon": 136.0,
            "tags": {"amenity": "cafe", "name": "喫茶", "wikidata": "Q9"},
        }
        found = osm.fetch_category("food", lambda url, data=None: {"elements": [cafe]})
        self.assertEqual([place["qid"] for place in found], ["Q9"])

    def test_the_regions_cover_every_shown_station(self) -> None:
        stations = json.loads((Path(__file__).parents[3] / "data" / "stations.json").read_text(encoding="utf-8"))
        shown = [s for s in stations if s["status"] == "open" and s["parent_id"] is None and s["lat"] is not None]
        outside = [
            s["name_ja"]
            for s in shown
            if not any(box[0] <= s["lat"] <= box[2] and box[1] <= s["lon"] <= box[3] for box in osm.REGIONS)
        ]
        self.assertEqual(outside, [])


class PlaceRuleTests(unittest.TestCase):
    def test_toji_was_founded_in_796(self) -> None:
        rule = place_rules.load()["corrections"]["Q1046403"]
        self.assertEqual(rule["founded"], "796")
        self.assertTrue(rule["source"].startswith("https://"))

    def test_correction_replaces_the_wikidata_year_and_keeps_its_source(self) -> None:
        corrected = place_rules.apply(
            [{"id": "Q1", "founded": "676"}, {"id": "Q2", "founded": "900"}],
            {"Q1": {"founded": "796", "source": "https://example.org/toji"}},
        )
        self.assertEqual(corrected[0], {"id": "Q1", "founded": "796", "founded_source": "https://example.org/toji"})
        self.assertEqual(corrected[1], {"id": "Q2", "founded": "900"})

    def test_correction_without_a_source_stops_the_refresh(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "rules.json"
            path.write_text('{"corrections": {"Q1": {"founded": "796"}}}', encoding="utf-8")
            with self.assertRaisesRegex(place_rules.PlaceRulesError, "no source"):
                place_rules.load(path)


class NearbyTests(unittest.TestCase):
    def test_walk_minutes(self) -> None:
        self.assertEqual(nearby.walk_minutes(0), 1)
        self.assertEqual(nearby.walk_minutes(400), 6)
        self.assertEqual(nearby.walk_minutes(nearby.WALK_RADIUS_M), 23)

    def test_walk_list_keeps_the_most_important_places(self) -> None:
        crowd = [spot(f"Q{100 + i}", (35.0 + i * 0.0001, 135.0), sitelinks=i) for i in range(20)]
        far = spot("Q99", (35.02, 135.0), sitelinks=500)
        rows = nearby.link([{"id": "S", "lat": 35.0, "lon": 135.0}], [], [*crowd, far])
        self.assertEqual(len(rows), nearby.MAX_WALK)
        self.assertEqual([row["place_id"] for row in rows][:2], ["Q108", "Q109"])
        self.assertEqual([row["rank"] for row in rows], list(range(1, nearby.MAX_WALK + 1)))

    def test_heritage_comes_before_sitelinks(self) -> None:
        crowd = [spot(f"Q{100 + i}", (35.0, 135.0 + i * 0.0001), sitelinks=50) for i in range(nearby.MAX_WALK)]
        heritage = spot("Q99", (35.01, 135.0), heritage="world_heritage")
        rows = nearby.link([{"id": "S", "lat": 35.0, "lon": 135.0}], [], [*crowd, heritage])
        self.assertIn("Q99", [row["place_id"] for row in rows])

    def test_world_heritage_comes_before_national_treasure(self) -> None:
        crowd = [spot(f"Q{100 + i}", (35.0, 135.0 + i * 0.0001), heritage="national_treasure") for i in range(12)]
        world = spot("Q99", (35.01, 135.0), heritage="world_heritage")
        rows = nearby.link([{"id": "S", "lat": 35.0, "lon": 135.0}], [], [*crowd, world])
        self.assertEqual(rows[-1]["place_id"], "Q99")
        self.assertNotIn("Q111", [row["place_id"] for row in rows])

    def test_every_kind_of_place_gets_a_place_in_the_walk_list(self) -> None:
        crowd = [spot(f"Q{100 + i}", (35.0, 135.0 + i * 0.0001), sitelinks=50) for i in range(20)]
        food = spot("osm:way/1", (35.005, 135.0), sitelinks=0, category="food")
        view = spot("osm:node/2", (35.006, 135.0), sitelinks=0, category="view")
        rows = nearby.link([{"id": "S", "lat": 35.0, "lon": 135.0}], [], [*crowd, food, view])
        chosen = [row["place_id"] for row in rows]
        self.assertEqual(len(chosen), nearby.MAX_WALK)
        self.assertIn("osm:way/1", chosen)
        self.assertIn("osm:node/2", chosen)

    def test_branch_pieces_are_not_joined(self) -> None:
        graph = nearby.neighbours([line([("A", None), ("B", None), ("X", "part-2"), ("Y", "part-2")])])
        self.assertEqual(graph["B"], {"A"})
        self.assertEqual(graph["X"], {"Y"})

    def test_rides_reach_two_stops(self) -> None:
        graph = nearby.neighbours([line([("A", None), ("B", None), ("C", None), ("D", None)])])
        self.assertEqual(nearby.reachable(graph, "A"), {"B": 1, "C": 2})


class PlaceDatabaseTests(unittest.TestCase):
    def test_places_reach_the_database(self) -> None:
        new = refresh.collect(
            fixtures.SECTIONS, fixtures.OTHER_STATIONS, request=fixtures.fake_request, locate=fixtures.locate
        )
        with tempfile.TemporaryDirectory() as folder:
            database = Path(folder) / "db.sqlite"
            refresh.refresh(Path(folder) / "data", database, "2027-01-01", new, "N02-26")
            connection = sqlite3.connect(database)
            place = connection.execute(
                "SELECT category, name_en, name_formal, city_en, founded, heritage, qid, license FROM place "
                "WHERE id = 'Q70001'"
            ).fetchall()
            ride = connection.execute(
                "SELECT via_station_id, stops, rank FROM station_place WHERE station_id = 'Q801551' AND stops"
            ).fetchall()
            photo = connection.execute("SELECT owner_type, owner_id FROM photo WHERE owner_type = 'place'").fetchall()
            count = connection.execute("SELECT value FROM dataset_meta WHERE key = 'place_count'").fetchall()
            connection.close()
        self.assertEqual(
            place, [("temple", "Tō-ji", "教王護国寺", "Minami-ku, Kyoto", "796", "world_heritage", "Q70001", "CC0-1.0")]
        )
        self.assertEqual(ride, [("Q8", 2, 8)])
        self.assertEqual(photo, [("place", "Q70001")])
        self.assertEqual(count, [("9",)])

    def test_openstreetmap_places_carry_their_licence_and_credit(self) -> None:
        new = refresh.collect(fixtures.SECTIONS, fixtures.OTHER_STATIONS, request=fixtures.fake_request)
        with tempfile.TemporaryDirectory() as folder:
            database = Path(folder) / "db.sqlite"
            refresh.refresh(Path(folder) / "data", database, "2027-01-01", new, "N02-26")
            connection = sqlite3.connect(database)
            rows = connection.execute(
                "SELECT id, website, osm_id, qid, source, license FROM place WHERE id IN ('osm:way/501', 'Q70001') "
                "ORDER BY id"
            ).fetchall()
            credit = connection.execute("SELECT value FROM dataset_meta WHERE key = 'attribution'").fetchone()[0]
            connection.close()
        self.assertEqual(
            rows,
            [
                ("Q70001", "https://toji.or.jp/", None, "Q70001", "wikidata", "CC0-1.0"),
                ("osm:way/501", "https://www.kyoto-ramen-koji.com/", "way/501", None, "openstreetmap", "ODbL-1.0"),
            ],
        )
        self.assertIn("© OpenStreetMap contributors, ODbL 1.0", credit)

import sqlite3
import tempfile
import unittest
from pathlib import Path

import nearby
import places
import refresh

from tests import fixtures, place_fixtures


def spot(identifier: str, point: tuple[float, float], sitelinks: int = 1, heritage: str | None = None) -> dict:
    return {"id": identifier, "lat": point[0], "lon": point[1], "sitelinks": sitelinks, "heritage": heritage}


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
        self.assertEqual(sorted(self.places), ["Q70001", "Q70002", "Q70003", "Q70004", "Q70006"])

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
                ("Q70006", 1, None, None, 1),
                ("Q70002", 4, None, None, 2),
                ("Q70001", 18, None, None, 3),
                ("Q70003", 3, "Q8", 2, 4),
            ],
        )

    def test_small_places_are_not_offered_a_ride_away(self) -> None:
        rides = {(r["station_id"], r["place_id"]) for r in self.new["station_places"] if r["stops"]}
        self.assertNotIn(("Q801551", "Q70004"), rides)
        self.assertIn(("Q7", "Q70002"), rides)

    def test_coverage_counts_stations_with_places(self) -> None:
        self.assertEqual(self.new["coverage"]["jr-west"]["shown_with_places"], 3)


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
        self.assertEqual(ride, [("Q8", 2, 4)])
        self.assertEqual(photo, [("place", "Q70001")])
        self.assertEqual(count, [("5",)])

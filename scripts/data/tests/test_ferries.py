import json
import tempfile
import unittest
from pathlib import Path

import ferries
import nearby
import places_db
import refresh

from tests.test_places import spot

STATION = {"id": "S", "lat": 35.0, "lon": 135.0}
FERRY = {"S": {"station": "S", "lat": 35.02, "lon": 135.0, "radius_m": 500, "minutes": 10}}


class FerryTests(unittest.TestCase):
    def rows(self, *found: dict) -> list[dict]:
        return nearby.link([STATION], [], list(found), frozenset(), FERRY)

    def test_an_island_is_reached_by_ferry_and_has_no_walk(self) -> None:
        shrine = spot("Q1", (35.021, 135.0), sitelinks=60)
        hall = spot("Q2", (35.02, 135.0))
        rows = self.rows(hall, shrine)
        self.assertEqual(
            [(row["place_id"], row["walk_min"], row["ferry_min"], row["rank"]) for row in rows],
            [("Q1", None, 10, 1), ("Q2", None, 10, 2)],
        )
        self.assertEqual({row["stops"] for row in rows}, {None})
        self.assertFalse(any(refresh.on_foot(row) for row in rows))

    def test_a_walk_comes_before_the_ferry_and_a_long_walk_is_not_needed(self) -> None:
        close, far = spot("Q1", (35.005, 135.0)), spot("Q2", (35.0, 135.025))
        island = spot("Q3", (35.02, 135.0))
        self.assertEqual([row["place_id"] for row in self.rows(close, far, island)], ["Q1", "Q3"])
        self.assertEqual([row["place_id"] for row in self.rows(far, island)], ["Q3"])

    def test_an_island_in_walking_range_is_listed_once_by_ferry(self) -> None:
        near = {"S": FERRY["S"] | {"lat": 35.008}}
        rows = nearby.link([STATION], [], [spot("Q1", (35.008, 135.0))], frozenset(), near)
        self.assertEqual([(row["walk_min"], row["ferry_min"]) for row in rows], [(None, 10)])

    def test_the_database_keeps_the_ferry_and_leaves_the_walk_empty(self) -> None:
        link = self.rows(spot("Q1", (35.02, 135.0)))
        row = places_db.rows({"places": [], "station_places": link})["station_place"][0]
        self.assertEqual(dict(zip(places_db.LINK_COLUMNS, row, strict=True))["ferry_min"], 10)
        self.assertIsNone(dict(zip(places_db.LINK_COLUMNS, row, strict=True))["walk_min"])

    def test_every_ferry_has_its_sources(self) -> None:
        loaded = ferries.load()
        self.assertEqual({(f["name_ja"], f["minutes"]) for f in loaded.values()}, {("宮島口駅", 10), ("伊予北条駅", 3)})
        self.assertEqual([landing["id"] for landing in ferries.landings(loaded)], ["ferry Q875417", "ferry Q899115"])
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "ferries.json"
            path.write_text(json.dumps([{"station": "S", "source": "https://example.org"}]), encoding="utf-8")
            with self.assertRaises(ferries.FerriesError):
                ferries.load(path)


if __name__ == "__main__":
    unittest.main()

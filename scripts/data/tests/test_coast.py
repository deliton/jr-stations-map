import io
import json
import unittest
import zipfile

import coast
import nearby

from tests.test_places import spot

SOUTH = [[135.0, 34.98], [135.1, 34.98], [135.1, 35.0], [135.0, 35.0], [135.0, 34.98]]
WEST = [[135.0, 35.0], [135.05, 35.0], [135.05, 35.03], [135.0, 35.03], [135.0, 35.0]]
NORTH = [[135.0, 35.01], [135.1, 35.01], [135.1, 35.03], [135.0, 35.03], [135.0, 35.01]]
POND = [[135.02, 35.012], [135.03, 35.012], [135.03, 35.022], [135.02, 35.022], [135.02, 35.012]]
STATION = {"id": "S", "lat": 34.995, "lon": 135.07}


def archive(*polygons: list) -> bytes:
    content = io.BytesIO()
    shapes = [{"properties": {}, "geometry": {"type": "Polygon", "coordinates": rings}} for rings in polygons]
    with zipfile.ZipFile(content, "w") as file:
        file.writestr("N03.geojson", json.dumps({"features": shapes}))
    return content.getvalue()


class CoastTests(unittest.TestCase):
    def wet(self, start: tuple[float, float], end: tuple[float, float], *polygons: list) -> bool:
        return bool(coast.over_water({"walk": (start, end)}, iter([archive(polygon) for polygon in polygons])))

    def test_a_walk_across_a_bay_is_over_water(self) -> None:
        self.assertTrue(self.wet((34.995, 135.07), (35.015, 135.07), [SOUTH], [NORTH]))

    def test_a_walk_across_two_towns_that_touch_is_not(self) -> None:
        self.assertFalse(self.wet((34.995, 135.01), (35.015, 135.02), [SOUTH], [WEST]))

    def test_a_narrow_channel_is_not_enough(self) -> None:
        near = [[lon, 35.004 if lat == 35.01 else lat] for lon, lat in NORTH]
        self.assertFalse(self.wet((34.995, 135.07), (35.015, 135.07), [SOUTH], [near]))

    def test_a_hole_in_the_land_counts_as_water(self) -> None:
        self.assertTrue(self.wet((35.011, 135.025), (35.025, 135.025), [NORTH, POND]))

    def test_a_place_out_at_sea_is_over_water(self) -> None:
        self.assertTrue(self.wet((34.995, 135.07), (35.009, 135.07), [SOUTH]))

    def test_a_place_at_the_station_needs_no_map(self) -> None:
        self.assertFalse(self.wet((34.995, 135.07), (34.995, 135.07)))


class WalkTests(unittest.TestCase):
    def test_only_the_new_walks_are_checked(self) -> None:
        listed = spot("Q1", (35.0, 135.07))
        far = spot("Q2", (35.015, 135.07))
        outing = spot("Q3", (34.996, 135.07), tier=1, category="park")
        self.assertEqual(set(nearby.new_walks([STATION], [listed, far, outing])), {("S", "Q3")})
        self.assertEqual(set(nearby.new_walks([STATION], [far, outing])), {("S", "Q2"), ("S", "Q3")})

    def test_a_place_across_the_bay_is_not_listed(self) -> None:
        far, dry = spot("Q1", (35.015, 135.07)), spot("Q2", (34.98, 135.07))
        rows = nearby.link([STATION], [], [far, dry], frozenset({("S", "Q1")}))
        self.assertEqual([row["place_id"] for row in rows], ["Q2"])


if __name__ == "__main__":
    unittest.main()

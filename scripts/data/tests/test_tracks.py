import json
import math
import tempfile
import unittest
from collections import defaultdict
from itertools import pairwise
from pathlib import Path
from unittest import mock

import build_db
import lanes
import mlit
import pins
import rails
import routes
import shapes
import tracks

STEP = 0.001
WEST = "jr-west"


def section(name: str, *points: tuple[float, float], operator: str = WEST) -> dict:
    return {
        "operator": operator,
        "shinkansen": False,
        "name": name,
        "points": [(135 + x * STEP, 35 + y * STEP) for x, y in points],
    }


def platform(name: str, line: str, *points: tuple[float, float]) -> dict:
    found = section(line, *points)
    return {"operator": WEST, "shinkansen": False, "line": line, "name": name, "track": found["points"]}


def station(sid: str, x: float, y: float) -> dict:
    return {"id": sid, "name_ja": f"{sid}駅", "lat": 35 + y * STEP, "lon": 135 + x * STEP}


def line(name: str, chain: str, **changes) -> dict:
    rows = [{"station": sid, "branch": None, "covered_by": None} for sid in chain]
    base = {"id": name, "operator": WEST, "kind": "conventional", "name_ja": name, "name_kind": "official"}
    return {**base, "loop": False, "sections": [], "stations": rows, **changes}


def decode(text: str) -> list[tuple[float, float]]:
    values, value, shift = [], 0, 0
    for character in text:
        byte = ord(character) - 63
        value |= (byte & 0x1F) << shift
        shift += 5
        if byte < 0x20:
            values.append(~(value >> 1) if value & 1 else value >> 1)
            value, shift = 0, 0
    points, lat, lon = [], 0, 0
    for index in range(0, len(values), 2):
        lat, lon = lat + values[index], lon + values[index + 1]
        points.append((lon / 1e5, lat / 1e5))
    return points


STATIONS = [station("W", -30, 0), station("H", 0, 0.2), station("E", 30, 0), station("N", 20, 20)]
MAIN = [
    section("東線", (-31, 0), (-29, 0)),
    section("東線", (-29, 0), (-1, 0)),
    section("東線", (-1, 0), (1, 0)),
    section("東線", (1, 0), (10, 0)),
    section("東線", (10, 0), (29, 0)),
    section("東線", (29, 0), (31, 0)),
]
NORTH = [
    section("北線", (-1, 0.4), (1, 0.4)),
    section("北線", (1, 0.4), (19, 20)),
    section("北線", (19, 20), (21, 20)),
]
PLATFORMS = [
    platform("W", "東線", (-31, 0), (-29, 0)),
    platform("H", "東線", (-1, 0), (1, 0)),
    platform("E", "東線", (29, 0), (31, 0)),
    platform("H", "北線", (-1, 0.4), (1, 0.4)),
    platform("N", "北線", (19, 20), (21, 20)),
]
LINES = [line("東線", "WHE"), line("北線", "HN")]


def near(rows: list[dict]) -> list[dict]:
    return [row for row in rows if row["level"] == tracks.NEAR]


class TrackCase(unittest.TestCase):
    def assertPoint(self, found: tuple[float, float], x: float, y: float, places: int = 4) -> None:
        self.assertAlmostEqual(found[0], 135 + x * STEP, places)
        self.assertAlmostEqual(found[1], 35 + y * STEP, places)


class StationTests(TrackCase):
    def setUp(self) -> None:
        self.result = tracks.derive(LINES, STATIONS, MAIN + NORTH, PLATFORMS)
        self.pins = {row["id"]: row for row in self.result["station_pins"]}

    def test_a_line_starts_and_ends_at_the_middle_of_its_platforms(self) -> None:
        found = [decode(row["polyline"]) for row in near(self.result["line_tracks"]) if row["line"] == "東線"]
        self.assertEqual(len(found), 1)
        ends = sorted((found[0][0], found[0][-1]))
        self.assertPoint(ends[0], -30, 0)
        self.assertPoint(ends[1], 30, 0)

    def test_a_pin_stands_on_the_track_of_its_only_line(self) -> None:
        self.assertPoint((self.pins["E"]["lon"], self.pins["E"]["lat"]), 30, 0)
        self.assertIsNone(self.pins["E"]["link"])

    def test_a_hub_pin_stands_between_its_platforms_and_reaches_every_line(self) -> None:
        hub = self.pins["H"]
        self.assertPoint((hub["lon"], hub["lat"]), 0, 0.2)
        feet = decode(hub["link"])
        self.assertPoint(feet[1], 0, 0)
        self.assertPoint(feet[3], 0, 0.4)

    def test_a_line_that_ends_at_the_hub_ends_at_the_foot_of_the_pin(self) -> None:
        found = [decode(row["polyline"]) for row in near(self.result["line_tracks"]) if row["line"] == "北線"]
        self.assertPoint(min(found[0]), 0, 0.4)

    def test_every_level_holds_every_line(self) -> None:
        held = {(row["line"], row["level"]) for row in self.result["line_tracks"]}
        self.assertEqual(held, {(name, level) for name in ("東線", "北線") for level in tracks.LEVELS})

    def test_a_station_without_a_platform_gets_a_pin_on_its_line(self) -> None:
        between = station("M", 15, 1)
        far = station("F", 15, 9)
        result = tracks.derive([line("東線", "WHMFE")], [*STATIONS, between, far], MAIN, PLATFORMS)
        found = {row["id"]: row for row in result["station_pins"]}
        self.assertPoint((found["M"]["lon"], found["M"]["lat"]), 15, 0)
        self.assertNotIn("F", found)


class RouteTests(TrackCase):
    def route(self, one: dict, sections: list[dict], platforms: list[dict] = PLATFORMS) -> routes.Route:
        return tracks.network([one], STATIONS, sections, platforms).routes[one["id"]]

    def test_a_hole_in_the_source_breaks_the_line_and_keeps_both_sides(self) -> None:
        cut = [part for part in MAIN if part["points"][0][0] != 135 + 10 * STEP]
        cut += [section("東線", (20, 0), (29, 0))]
        one = line("東線", "WHE")
        found = tracks.network([one], STATIONS, cut, PLATFORMS)
        self.assertEqual(found.routes["東線"].breaks, [("H", "E")])
        self.assertEqual(len(tracks.paths(found, "東線", {})), 2)

    def test_a_small_gap_between_two_ends_is_closed(self) -> None:
        cut = [part for part in MAIN if part["points"][0][0] != 135 + 10 * STEP]
        cut += [section("東線", (10.5, 0), (29, 0))]
        self.assertEqual(self.route(line("東線", "WHE"), cut).breaks, [])

    def test_a_dead_end_is_not_joined_to_its_own_platform(self) -> None:
        short = [section("東線", (0, 0), (0.6, 0)), section("東線", (0.6, 0), (30, 0))]
        track = rails.build(short, [platform("H", "東線", (0, 0), (0.6, 0))])
        self.assertEqual(rails.gaps(track), [])

    def test_a_spur_beyond_the_stations_is_left_out_and_a_second_track_is_kept(self) -> None:
        spur = section("東線", (10, 0), (12, 3))
        second = section("東線", (1, 0), (5, 1), (10, 0))
        found = tracks.network([line("東線", "WHE")], STATIONS, [*MAIN, spur, second], PLATFORMS)
        kept = {found.rails.edges[index].points for index in found.routes["東線"].edges}
        self.assertIn(tuple(second["points"]), kept)
        self.assertNotIn(tuple(spur["points"]), kept)

    def test_a_popular_line_follows_only_the_track_between_its_stations(self) -> None:
        second = section("東線", (1, 0), (5, 1), (10, 0))
        popular = line("快速", "HE", name_kind="popular", sections=[{"line": "東線", "from": "H", "to": "E"}])
        found = tracks.network([LINES[0], popular], STATIONS, [*MAIN, second], PLATFORMS)
        kept = {found.rails.edges[index].points for index in found.routes["快速"].edges}
        self.assertNotIn(tuple(second["points"]), kept)
        self.assertIn(tuple(MAIN[4]["points"]), kept)

    def test_a_branch_leaves_from_the_nearest_track_of_the_line(self) -> None:
        one = line("東線", "WHE")
        one["stations"].append({"station": "N", "branch": "H", "covered_by": None})
        branch = [section("東線", (10, 0), (19, 20)), section("東線", (19, 20), (21, 20))]
        found = self.route(one, MAIN + branch, [*PLATFORMS[:3], platform("N", "東線", (19, 20), (21, 20))])
        self.assertEqual(len(found.stops["N"]), 1)
        self.assertEqual(found.unreached, [])

    def test_a_branch_the_source_does_not_reach_is_reported(self) -> None:
        one = line("東線", "WHE")
        one["stations"].append({"station": "N", "branch": "H", "covered_by": None})
        alone = [*PLATFORMS[:3], platform("N", "東線", (19, 20), (21, 20))]
        found = self.route(one, [*MAIN, section("東線", (19, 20), (21, 20))], alone)
        self.assertEqual(found.unreached, [("H", "N")])

    def test_the_track_between_the_ends_of_two_branches_is_drawn(self) -> None:
        sides = [
            section("東線", (-1, 0), (-1, 10)),
            section("東線", (-1, 10), (-1, 12)),
            section("東線", (29, 0), (29, 10)),
            section("東線", (29, 10), (29, 12)),
        ]
        top = section("東線", (-1, 12), (29, 12))
        stands = [platform("P", "東線", (-1, 10), (-1, 12)), platform("Q", "東線", (29, 10), (29, 12))]
        one = line("東線", "WHE", links=[["P", "Q"]])
        one["stations"] += [{"station": "P", "branch": "H"}, {"station": "Q", "branch": "E"}]
        places = [*STATIONS, station("P", -1, 11), station("Q", 29, 11)]
        with_top, without = (
            tracks.network([one], places, sections, [*PLATFORMS, *stands])
            for sections in ([*MAIN, *sides, top], [*MAIN[:3], MAIN[5], *sides])
        )
        drawn = [with_top.rails.edges[index].points for index in with_top.seen["東線"]]
        self.assertIn(tuple(top["points"]), drawn)
        self.assertEqual(with_top.routes["東線"].unreached, [])
        self.assertIn(("P", "Q"), without.routes["東線"].unreached)

    def test_a_link_to_a_station_without_a_platform_draws_nothing(self) -> None:
        plain, linked = (self.route(line("東線", "WHE", links=links), MAIN) for links in ([], [["E", "N"]]))
        self.assertEqual(linked.edges, plain.edges)
        self.assertEqual(linked.unreached, [])

    def test_a_loop_closes(self) -> None:
        ring = [section("東線", (31, 0), (31, 9), (-31, 9), (-31, 0))]
        found = tracks.network([line("東線", "WHE", loop=True)], STATIONS, MAIN + ring, PLATFORMS)
        path = tracks.paths(found, "東線", {})[0]
        self.assertEqual(path[0][0], path[-1][0])

    def test_a_line_changes_platform_when_the_next_track_starts_elsewhere(self) -> None:
        sections = [
            *MAIN[:3],
            section("東線", (-1, 2), (1, 2)),
            section("東線", (1, 2), (29, 0)),
            MAIN[5],
        ]
        found = self.route(line("東線", "WHE"), sections, [*PLATFORMS[:3], platform("H", "東線", (-1, 2), (1, 2))])
        self.assertEqual(len(found.stops["H"]), 2)
        self.assertEqual(found.breaks, [])


class LaneTests(TrackCase):
    SHARED = [
        section("東線", (1, 0), (10, 0)),
        section("東線", (10, 0), (29, 0)),
        section("東線", (29, 0), (31, 0)),
        section("北線", (10, 0), (1, 0)),
        section("北線", (10, 0), (19, 20)),
        section("北線", (19, 20), (21, 20)),
        section("東線", (-1, 0), (1, 0)),
        section("北線", (-1, 0), (1, 0)),
    ]

    def rows(self, lines: list[dict]) -> dict[str, dict]:
        stops = [PLATFORMS[1], platform("H", "北線", (-1, 0), (1, 0)), PLATFORMS[2], PLATFORMS[4]]
        return {r["line"]: r for r in near(tracks.derive(lines, STATIONS, self.SHARED, stops)["line_tracks"])}

    def lane(self, row: dict, x: float, y: float) -> float:
        points = decode(row["polyline"])
        index = min(range(len(points)), key=lambda i: rails.metres(points[i], (135 + x * STEP, 35 + y * STEP)))
        marks = [mark.split(":") for mark in (row["lanes"] or "0:0").split()]
        value = [float(lane) for start, lane in marks if int(start) <= index][-1]
        return value if points[0][0] < points[-1][0] else -value

    def test_two_lines_on_one_track_run_side_by_side_on_the_side_they_leave(self) -> None:
        rows = self.rows([line("東線", "HE"), line("北線", "HN")])
        self.assertEqual(self.lane(rows["北線"], 1, 0), -0.5)
        self.assertEqual(self.lane(rows["東線"], 1, 0), 0.5)
        self.assertEqual(self.lane(rows["東線"], 25, 0), 0.0)

    def test_an_official_line_hides_only_under_the_popular_line_that_covers_it(self) -> None:
        official = line("東線", "HE")
        for row in official["stations"]:
            row["covered_by"] = "快速"
        popular = line("快速", "HE", name_kind="popular", sections=[{"line": "東線", "from": "H", "to": "E"}])
        rows = self.rows([official, popular])
        self.assertEqual(sorted(rows), ["快速"])
        self.assertIsNone(rows["快速"]["lanes"])

    def test_a_side_track_of_a_covered_line_is_not_left_behind(self) -> None:
        official = line("東線", "WHE")
        for row in official["stations"][1:]:
            row["covered_by"] = "快速"
        popular = line("快速", "HE", name_kind="popular", sections=[{"line": "東線", "from": "H", "to": "E"}])
        side = section("東線", (10, 0), (15, 1), (29, 0))
        found = tracks.network([official, popular], STATIONS, [*MAIN, side], PLATFORMS)
        self.assertEqual({found.rails.edges[index].points[0][0] < 135 for index in found.seen["東線"]}, {True})
        self.assertEqual(len(found.seen["東線"]), 3)

    def test_a_path_does_not_turn_back_on_itself(self) -> None:
        zigzag = [section("東線", (0, 0), (10, 0)), section("東線", (10, 0), (0, 2))]
        track = rails.build(zigzag, [])
        self.assertEqual(len(lanes.trails(track, {0, 1})), 2)


class PieceTests(TrackCase):
    def test_a_long_line_is_cut_away_from_a_lane_change(self) -> None:
        points = [(135 + index * 0.01, 35.0) for index in range(60)]
        cuts = tracks.chunks(points, [(0, 0.0), (22, 0.5)])
        self.assertEqual(cuts[0], (0, 24))
        self.assertEqual(cuts[-1][1], 59)
        self.assertTrue(all(a[1] == b[0] for a, b in zip(cuts, cuts[1:], strict=False)))

    def test_a_piece_carries_the_lane_it_starts_in(self) -> None:
        points = [(135 + index * 0.01, 35.0) for index in range(6)]
        marks = [(0, 0.0), (2, 0.5), (4, -1.0)]
        self.assertEqual(tracks.piece(points, marks, 3, 5)["lanes"], "0:0.5 1:-1")
        self.assertIsNone(tracks.piece(points, marks, 0, 2)["lanes"])
        self.assertEqual(tracks.piece(points, marks, 0, 2)["box"], [35.0, 35.0, 135.0, 135.02])

    def test_a_far_platform_does_not_pull_the_pin(self) -> None:
        track = rails.build(
            [section("東線", (-1, 0), (1, 0)), section("北線", (-1, 5), (1, 5))],
            [platform("H", "東線", (-1, 0), (1, 0)), platform("H", "北線", (-1, 5), (1, 5))],
        )
        place = pins.pin(set(track.platforms["H"]))
        self.assertPoint(place.point, 0, 0)
        self.assertPoint(decode(shapes.encode(pins.link(place)))[1], 0, 5)

    def test_a_platform_the_line_only_touches_leaves_no_empty_piece(self) -> None:
        fork = [
            section("東線", (0, 30), (0, 28)),
            section("東線", (0, 28), (0, 0)),
            section("東線", (0, 0), (2, 0)),
            section("東線", (0, 0), (0, -28)),
            section("東線", (0, -28), (0, -30)),
            section("北線", (-1.2, 0.2), (-0.2, 0.2)),
            section("北線", (-1.2, 0.2), (-30, 0.2)),
            section("北線", (-30, 0.2), (-32, 0.2)),
        ]
        stands = [
            platform("A", "東線", (0, 30), (0, 28)),
            platform("H", "東線", (0, 0), (2, 0)),
            platform("B", "東線", (0, -28), (0, -30)),
            platform("H", "北線", (-1.2, 0.2), (-0.2, 0.2)),
            platform("C", "北線", (-30, 0.2), (-32, 0.2)),
        ]
        places = [station("A", 0, 29), station("H", 0, 0), station("B", 0, -29), station("C", -31, 0.2)]
        data = tracks.derive([line("東線", "AHB"), line("北線", "HC")], places, fork, stands)
        self.assertTrue(near(data["line_tracks"]))
        self.assertTrue(all(len(set(decode(row["polyline"]))) > 1 for row in data["line_tracks"]))

    def test_the_stretches_the_source_lacks_are_listed(self) -> None:
        route = routes.Route()
        route.breaks.append(("A", "B"))
        route.unreached.append(("B", "C"))
        net = tracks.Network(rails.build([], []), {"東線": route}, {}, {})
        self.assertEqual(tracks.faults(net), ["東線: no track from A to B", "東線: no branch from B to C"])

    def test_an_end_that_is_not_on_the_platform_stays(self) -> None:
        track = rails.build([MAIN[2]], [PLATFORMS[1]])
        points = [(135.5, 35.0), (135.6, 35.0)]
        self.assertEqual(pins.ending(points, track.platforms["H"][0], (135.0, 35.0)), points)


class CommandTests(unittest.TestCase):
    def test_tracks_and_pins_reach_the_database_rows(self) -> None:
        data = tracks.derive(LINES, STATIONS, MAIN + NORTH, PLATFORMS)
        kept = [one for one in STATIONS if one["id"] != "W"]
        data |= {"stations": kept, "meta": {"mlit_edition": "N02-25"}}
        rows = build_db.line_track_rows(data)
        self.assertEqual(len(rows), len(data["line_tracks"]))
        self.assertEqual(rows[0][:2], ("東線", 0))
        self.assertEqual(rows[0][-2:], ("mlit-N02-25", "CC-BY-4.0"))
        self.assertEqual([row[0] for row in build_db.station_pin_rows(data)], ["E", "H", "N"])

    def test_the_command_writes_both_tables(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            data = Path(folder)
            (data / "lines.json").write_text(json.dumps(LINES), encoding="utf-8")
            (data / "stations.json").write_text(json.dumps(STATIONS), encoding="utf-8")
            archive = data / "n02.zip"
            archive.write_bytes(b"")
            with (
                mock.patch.object(mlit, "jr_sections", return_value=MAIN + NORTH),
                mock.patch.object(mlit, "jr_stations", return_value=PLATFORMS),
            ):
                self.assertEqual(tracks.main(["--data", folder, "--n02", str(archive)]), 0)
            self.assertEqual(len(json.loads((data / "station_pins.json").read_text(encoding="utf-8"))), 4)
            self.assertEqual(len(json.loads((data / "line_tracks.json").read_text(encoding="utf-8"))), 6)


class BundledTrackTests(unittest.TestCase):
    DATA = Path(__file__).resolve().parents[3] / "data"
    CELL = 0.0002
    CROSSING = [(143.54931, 43.83951)]
    STEP_M = 18
    DETOUR = 2.0
    SLACK_M = 1000
    BETWEEN_BRANCHES = [("Q898571", "Q898787"), ("Q7497262", "Q843973"), ("Q5355514", "Q5356132")]
    NOT_JOINED = {frozenset(("堂島", "広田")), frozenset(("三井野原", "出雲坂根")), frozenset(("若井", "窪川"))}

    @classmethod
    def read(cls, name: str) -> list[dict]:
        return json.loads((cls.DATA / f"{name}.json").read_text(encoding="utf-8"))

    @classmethod
    def setUpClass(cls) -> None:
        cls.tracks = {row["id"]: decode(row["polyline"]) for row in near(cls.read("line_tracks"))}
        cls.pins = {row["id"]: row for row in cls.read("station_pins")}
        cls.cells = defaultdict(set)
        for name, points in cls.tracks.items():
            for point in cls.dense(points):
                cls.cells[cls.cell(point)].add(name)

    @classmethod
    def cell(cls, point: tuple[float, float]) -> tuple[int, int]:
        return round(point[0] / cls.CELL), round(point[1] / cls.CELL)

    @staticmethod
    def dense(points: list[tuple[float, float]]) -> list[tuple[float, float]]:
        found = [points[0]]
        for a, b in zip(points, points[1:], strict=False):
            steps = max(1, math.ceil(rails.metres(a, b) / 10))
            found += [(a[0] + (b[0] - a[0]) * i / steps, a[1] + (b[1] - a[1]) * i / steps) for i in range(1, steps + 1)]
        return found

    def joined(self, start: dict, end: dict) -> bool:
        first, last = ((row["lon"], row["lat"]) for row in (start, end))
        goals, start_cells = ({cell for cell in self.beside(row) if cell in self.cells} for row in (end, start))
        steps = (rails.metres(first, last) * self.DETOUR + self.SLACK_M) / self.STEP_M
        seen, frontier = set(start_cells), start_cells
        while frontier and steps > 0 and not seen & goals:
            frontier = {cell for x, y in frontier for cell in self.square(x, y) if cell in self.cells} - seen
            seen |= frontier
            steps -= 1
        return bool(seen & goals)

    def beside(self, pin: dict) -> set[tuple[int, int]]:
        points = self.dense([(pin["lon"], pin["lat"]), *decode(pin["link"] or "")])
        return {cell for point in points for cell in self.square(*self.cell(point))}

    @staticmethod
    def square(x: int, y: int) -> set[tuple[int, int]]:
        return {(x + dx, y + dy) for dx in (-1, 0, 1) for dy in (-1, 0, 1)}

    def neighbours(self) -> set[tuple[str, str]]:
        pairs = {tuple(pair) for one in self.read("lines") for pair in one.get("links", ())}
        for one in self.read("lines"):
            groups = defaultdict(list)
            for row in one["stations"]:
                groups[row["branch"]].append(row["station"])
            pairs |= {tuple(sorted(pair)) for chain in groups.values() for pair in pairwise(chain)}
        return {pair for pair in pairs if set(pair) <= set(self.pins)}

    def test_neighbouring_stations_are_joined_by_track(self) -> None:
        names = {row["id"]: row["name_ja"].removesuffix("駅") for row in self.read("stations")}
        apart = {
            frozenset((names[a], names[b]))
            for a, b in self.neighbours() | set(self.BETWEEN_BRANCHES)
            if not self.joined(self.pins[a], self.pins[b])
        }
        self.assertEqual(apart, self.NOT_JOINED)

    def around(self, point: tuple[float, float]) -> set[str]:
        x, y = self.cell(point)
        return {name for dx in (-1, 0, 1) for dy in (-1, 0, 1) for name in self.cells.get((x + dx, y + dy), ())}

    def test_no_line_ends_loose_around_a_station(self) -> None:
        stops = defaultdict(set)
        for row in self.pins.values():
            for point in self.dense([(row["lon"], row["lat"]), *decode(row["link"] or "")]):
                stops[self.cell(point)].add(row["id"])
        loose = []
        for name, points in self.tracks.items():
            for end in (points[0], points[-1]):
                x, y = self.cell(end)
                at_stop = any((x + dx, y + dy) in stops for dx in (-1, 0, 1) for dy in (-1, 0, 1))
                if not at_stop and not self.around(end) - {name}:
                    loose.append(end)
        self.assertEqual(sorted(loose), self.CROSSING)

    def test_every_open_station_of_a_line_has_a_pin(self) -> None:
        status = {row["id"]: row["status"] for row in self.read("stations")}
        served = {row["station"] for one in self.read("lines") for row in one["stations"]}
        self.assertEqual([sid for sid in sorted(served) if status[sid] == "open" and sid not in self.pins], [])

    def test_every_pin_stands_by_a_track(self) -> None:
        far = [row["id"] for row in self.pins.values() if not row["link"] and not self.around((row["lon"], row["lat"]))]
        self.assertEqual(far, [])

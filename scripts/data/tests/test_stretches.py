import json
import unittest
from pathlib import Path

import build_db
import dataset
import line_rules
import stretches

ROOT = Path(__file__).resolve().parents[3]
COORDS = {name: (35.0, 135.0 + index * 0.01) for index, name in enumerate("ABCDEFGH")}


def graph(*chains: str) -> dict[str, set[str]]:
    found: dict[str, set[str]] = {}
    for chain in chains:
        for first, second in zip(chain, chain[1:], strict=False):
            found.setdefault(first, set()).add(second)
            found.setdefault(second, set()).add(first)
    return found


def placed(layout: stretches.Layout) -> dict[str | None, str]:
    found: dict[str | None, str] = {}
    for row in layout.rows:
        found[row["branch"]] = found.get(row["branch"], "") + row["station"]
    return found


class RouteTests(unittest.TestCase):
    def test_a_branch_leaves_from_its_junction_and_ends_apart(self) -> None:
        layout = stretches.along((["A", "D"], [["B", "F"]]), graph("ABCD", "BEF"), COORDS)
        self.assertEqual(placed(layout), {None: "ABCD", "B": "EF"})
        self.assertEqual(layout.branches, [{"id": "B", "from": "B", "to": None}])

    def test_a_second_track_joins_the_line_again(self) -> None:
        layout = stretches.along((["A", "B", "C", "D"], [["B", "E", "D"]]), graph("ABCD", "BED"), COORDS)
        self.assertEqual(placed(layout), {None: "ABCD", "B": "E"})
        self.assertEqual(layout.branches, [{"id": "B", "from": "B", "to": "D"}])
        self.assertEqual(layout.links, [["D", "E"]])

    def test_two_branches_of_one_junction_stay_apart(self) -> None:
        layout = stretches.along((["A", "C"], [["B", "E"], ["B", "F"]]), graph("ABC", "BE", "BF"), COORDS)
        self.assertEqual(placed(layout), {None: "ABC", "B": "E", "B-2": "F"})
        self.assertEqual([branch["from"] for branch in layout.branches], ["B", "B"])

    def test_a_branch_can_leave_from_another_branch(self) -> None:
        layout = stretches.along((["A", "C"], [["B", "F"], ["E", "G"]]), graph("ABC", "BEF", "EG"), COORDS)
        self.assertEqual(placed(layout), {None: "ABC", "B": "EF", "E": "G"})

    def test_a_station_the_route_misses_hangs_from_the_nearest_one(self) -> None:
        layout = stretches.along((["A", "C"], []), graph("ABC", "GH"), COORDS)
        self.assertEqual(placed(layout), {None: "ABC", "C": "GH"})

    def test_a_route_with_no_track_over_a_long_way_stops_the_refresh(self) -> None:
        far = COORDS | {"H": (36.0, 137.0)}
        with self.assertRaisesRegex(stretches.RouteError, "no way from A to H"):
            stretches.along((["A", "H"], []), graph("AB"), far)


class BranchTableTests(unittest.TestCase):
    def test_every_branch_of_a_line_has_a_row(self) -> None:
        branches = [{"id": "B", "from": "B", "to": None}, {"id": "B-2", "from": "B", "to": "D"}]
        rows = build_db.line_branch_rows({"lines": [{"id": "x", "branches": branches}, {"id": "y", "branches": []}]})
        self.assertEqual(rows, [("x", "B", "B", None), ("x", "B-2", "B", "D")])


class BundledRouteTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        data = dataset.load(ROOT / "data")
        cls.names = {station["id"]: station["name_ja"].removesuffix("駅") for station in data["stations"]}
        cls.lines = {(line["name_ja"], line["operator"]): line for line in data["lines"]}

    def order(self, name: str, operator: str) -> list[str]:
        line = self.lines[name, operator]
        ends = {branch["id"]: branch for branch in line["branches"]}
        pieces: dict[str | None, list[str]] = {}
        for row in line["stations"]:
            pieces.setdefault(row["branch"], []).append(row["station"])
        found = []
        for key, own in pieces.items():
            branch = ends.get(key, {"from": None, "to": None})
            found.append(" ".join(self.names[s] for s in (branch["from"], *own, branch["to"]) if s))
        return found

    def test_neighbours_match_the_track(self) -> None:
        cases = {
            ("磐越西線", "jr-east"): ["広田 会津若松 堂島"],
            ("石北本線", "jr-hokkaido"): ["瀬戸瀬 遠軽 安国"],
            ("成田線", "jr-east"): ["佐倉 酒々井 成田", "成田 空港第2ビル 成田空港"],
            ("南武線", "jr-east"): ["川崎 尻手 矢向"],
            ("函館本線", "jr-hokkaido"): ["渡島砂原 掛澗 尾白内 東森 森"],
            ("東海道本線", "jr-central"): ["大垣 垂井 関ケ原"],
            ("美濃赤坂線", "jr-central"): ["大垣 荒尾 美濃赤坂"],
            ("長崎本線", "jr-kyushu"): ["肥前古賀 現川 浦上", "西浦上 浦上 長崎"],
            ("中央本線", "jr-east"): ["岡谷 川岸 辰野 信濃川島 小野 塩尻"],
            ("東海道本線", "jr-east"): ["武蔵小杉 羽沢横浜国大"],
        }
        for (name, operator), expected in cases.items():
            order = self.order(name, operator)
            for stretch in expected:
                with self.subTest(line=name, stretch=stretch):
                    self.assertTrue(any(stretch in piece for piece in order), order)

    def test_stations_of_other_lines_are_not_on_the_line(self) -> None:
        for name, operator, station in (
            ("武蔵野線", "jr-east", "北小金"),
            ("武蔵野線", "jr-east", "馬橋"),
            ("東北本線", "jr-east", "池袋"),
            ("南武線", "jr-east", "鶴見"),
            ("東海道本線", "jr-central", "荒尾"),
        ):
            with self.subTest(line=name, station=station):
                self.assertNotIn(station, " ".join(self.order(name, operator)).split())

    def test_every_branch_leaves_from_a_station_listed_before_it(self) -> None:
        for (name, _), line in self.lines.items():
            seen: set[str] = set()
            ends = {branch["id"]: branch for branch in line["branches"]}
            opened: set[str | None] = set()
            for row in line["stations"]:
                branch = ends.get(row["branch"] or "")
                if branch and row["branch"] not in opened:
                    with self.subTest(line=name, branch=row["branch"]):
                        self.assertIn(branch["from"], seen)
                        self.assertTrue(branch["to"] is None or branch["to"] in seen)
                opened.add(row["branch"])
                seen.add(row["station"])

    def test_every_route_has_a_reason_and_names_a_line(self) -> None:
        raw = json.loads(line_rules.RULES.read_text(encoding="utf-8"))
        ids = {line["id"] for line in self.lines.values()}
        for key, route in raw["routes"].items():
            with self.subTest(line=key):
                self.assertIn(key, ids)
                self.assertTrue(route["reason"])


if __name__ == "__main__":
    unittest.main()

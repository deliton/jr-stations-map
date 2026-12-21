import json
import unittest
from pathlib import Path

import line_rules
import lines
import popular

DATA = Path(__file__).resolve().parents[3] / "data"


def station(sid: str, lon: float, name: str | None = None, operators: tuple[str, ...] = ("jr-east",)) -> dict:
    return {
        "id": sid,
        "name_ja": name or f"{sid}駅",
        "name_en": None,
        "operators": list(operators),
        "parent_id": None,
        "lat": 35.0,
        "lon": lon,
        "status": "open",
    }


def item(qid: str, name: str, operators: tuple[str, ...] = ("jr-east",), color: str | None = "112233") -> dict:
    return {"id": qid, "name_ja": name, "name_en": None, "color": color, "operators": list(operators), "types": []}


def neighbours(*names: str, line: str | None = None) -> list[dict]:
    return [{"station": a, "adjacent": b, "line": line} for a, b in zip(names, names[1:], strict=False)]


def data(stations: list[dict], adjacency: list[dict], station_lines: list[tuple[str, str]], items: list[dict]) -> dict:
    return {
        "stations": stations,
        "codes": [],
        "adjacency": adjacency,
        "station_lines": [{"station": s, "line": line} for s, line in station_lines],
        "line_items": items,
    }


def summary(found: list[dict]) -> dict[str, list[tuple[str, str | None]]]:
    return {line["id"]: [(row["station"], row["branch"]) for row in line["stations"]] for line in found}


class RegionalItemTests(unittest.TestCase):
    def setUp(self) -> None:
        stations = [station("A", 139.0), station("B", 138.9), station("C", 138.8), station("D", 138.7)]
        both = [(s, line) for s in "ABCD" for line in ("Q1", "Q2")]
        items = [item("Q1", "東海道本線"), item("Q2", "東海道線 (静岡地区)")]
        self.data = data(stations, neighbours("A", "B", "C", "D"), both, items)

    def test_without_the_alias_a_station_on_both_items_loses_its_neighbours(self) -> None:
        found, _ = lines.derive(self.data)
        self.assertEqual(found, [])

    def test_with_the_alias_the_regional_item_joins_its_official_line(self) -> None:
        rules = line_rules.Rules(aliases={"Q2": "Q1"})
        found, _ = lines.derive(self.data, rules=rules)
        self.assertEqual(summary(found), {"Q1-jr-east": [(s, None) for s in "ABCD"]})

    def test_an_ignored_item_lets_the_line_it_spans_keep_its_neighbours(self) -> None:
        rules = line_rules.Rules(ignored=frozenset({"Q2"}))
        found, _ = lines.derive(self.data, rules=rules)
        self.assertEqual(list(summary(found)), ["Q1-jr-east"])

    def test_qualified_neighbours_follow_the_alias(self) -> None:
        folded = line_rules.fold(
            {"adjacency": neighbours("A", "B", line="Q2"), "station_lines": [{"station": "A", "line": "Q2"}]},
            line_rules.Rules(aliases={"Q2": "Q1"}),
        )
        self.assertEqual(folded["adjacency"], [{"station": "A", "adjacent": "B", "line": "Q1"}])
        self.assertEqual(folded["station_lines"], [{"station": "A", "line": "Q1"}])


class OperatorTests(unittest.TestCase):
    def found(self, rules: line_rules.Rules) -> list[str]:
        stations = [station("A", 139.0, operators=("jr-east", "jr-central")), station("B", 138.9)]
        stations[1]["operators"] = ["jr-east", "jr-central"]
        items = [
            item("Q1", "東海道新幹線", ("jr-central",)),
            item("Q2", "つくばエクスプレス", ()),
            item("Q3", "美濃赤坂線", ()),
            item("Q4", "東海道貨物線"),
        ]
        adjacency = [row for line in ("Q1", "Q2", "Q3", "Q4") for row in neighbours("A", "B", line=line)]
        found, _ = lines.derive(data(stations, adjacency, [], items), rules=rules)
        return sorted(line["id"] for line in found)

    def test_a_line_is_kept_only_under_a_jr_company_its_item_names(self) -> None:
        self.assertEqual(self.found(line_rules.Rules()), ["Q1-jr-central", "Q4-jr-east"])

    def test_only_jr_lines_under_a_company_that_runs_them_are_kept(self) -> None:
        rules = line_rules.Rules(jr_lines=frozenset({"Q3"}), excluded=frozenset({"Q4"}))
        self.assertEqual(self.found(rules), ["Q1-jr-central", "Q3-jr-central", "Q3-jr-east"])


class SignalStationTests(unittest.TestCase):
    def test_a_signal_station_is_left_out_and_its_neighbours_are_joined(self) -> None:
        stations = [station("A", 139.0), station("S", 138.9, "新鶴見信号場"), station("B", 138.8)]
        stations.append(station("T", 138.7, "西新得信号場"))
        adjacency = neighbours("A", "S", "B", "T", line="Q1")
        found, _ = lines.derive(data(stations, adjacency, [], [item("Q1", "武蔵野線")]))
        self.assertEqual(summary(found), {"Q1-jr-east": [("A", None), ("B", None)]})

    def test_a_piece_made_only_of_a_signal_station_and_one_station_disappears(self) -> None:
        pairs = {frozenset(("A", "B")), frozenset(("C", "S"))}
        self.assertEqual(line_rules.contract(pairs, {"S"}), {frozenset(("A", "B"))})


class ColorTests(unittest.TestCase):
    def test_a_rule_colour_replaces_a_missing_or_wrong_wikidata_colour(self) -> None:
        rules = line_rules.Rules(colors={"Q1": "E60012", "demo-x": "0072BC"})
        self.assertEqual(line_rules.colored({"qid": "Q1", "id": "Q1-x", "color": None}, rules)["color"], "E60012")
        self.assertEqual(line_rules.colored({"qid": None, "id": "demo-x", "color": None}, rules)["color"], "0072BC")
        self.assertEqual(line_rules.colored({"qid": "Q2", "id": "Q2-x", "color": "FF0000"}, rules)["color"], "FF0000")


class NumberedStopTests(unittest.TestCase):
    def test_a_rapid_section_keeps_only_the_stations_numbered_for_the_line(self) -> None:
        coords = {s: (35.0, 139.0 - index / 10) for index, s in enumerate("ABCDE")}
        graph = lines.graph_of({frozenset(p) for p in zip("ABCDE", "BCDE", strict=False)}, coords)
        codes = {"A": {"number": ["JC01"]}, "C": {"number": ["JB10", "JC02"]}, "D": {"number": ["JB11"]}}
        network = popular.Network({("L1", "x"): graph}, coords, codes, {})
        section = {"line": "L1", "from": "A", "to": "E"}
        wanted = {"id": "demo", "operator": "x", "name_ja": "デモ線", "number_prefix": "JC"}
        local, _ = popular.apply([], [{**wanted, "sections": [section]}], network)
        rapid, _ = popular.apply([], [{**wanted, "sections": [{**section, "stops": "numbered"}]}], network)
        self.assertEqual([row["station"] for row in local[0]["stations"]], ["A", "B", "C", "D", "E"])
        self.assertEqual(
            [(row["station"], row["code"]) for row in rapid[0]["stations"]], [("A", "JC01"), ("C", "JC02"), ("E", None)]
        )


class BundledLineTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.lines = json.loads((DATA / "lines.json").read_text(encoding="utf-8"))
        cls.items = {entry["id"]: entry for entry in json.loads((DATA / "line_items.json").read_text(encoding="utf-8"))}
        cls.rules = line_rules.load()

    def test_every_line_belongs_to_a_jr_company_that_runs_it(self) -> None:
        wrong = [line["id"] for line in self.lines if not line_rules.keep(line, self.items, self.rules)]
        self.assertEqual(wrong, [])

    def test_only_lines_with_a_real_gap_are_in_pieces(self) -> None:
        split = sorted(line["qid"] or line["id"] for line in self.lines if lines.pieces(line) > 1)
        self.assertEqual(split, sorted(self.rules.real_gaps))

    def test_every_line_has_a_colour_unless_none_exists(self) -> None:
        uncoloured = sorted(line["qid"] or line["id"] for line in self.lines if not line["color"])
        self.assertEqual(uncoloured, sorted(self.rules.no_official_color))

    def test_no_signal_station_is_listed_on_a_line(self) -> None:
        stations = {s["id"]: s for s in json.loads((DATA / "stations.json").read_text(encoding="utf-8"))}
        listed = {row["station"] for line in self.lines for row in line["stations"]}
        self.assertEqual(sorted(s for s in listed if line_rules.is_signal(stations[s])), [])

    def test_the_tokyo_lines_people_know_by_name_are_built(self) -> None:
        names = {line["name_ja"] for line in self.lines if line["operator"] == "jr-east"}
        wanted = {"中央線快速", "中央・総武線各駅停車", "京浜東北線", "埼京線", "湘南新宿ライン", "宇都宮線"}
        wanted |= {"横須賀・総武快速線", "常磐線快速", "常磐線各駅停車", "東海道線", "山手線"}
        self.assertEqual(wanted - names, set())


class MainPieceTests(unittest.TestCase):
    def test_a_line_marked_main_only_drops_the_piece_its_through_trains_add(self) -> None:
        stations = [station(s, 139.0 - index / 10) for index, s in enumerate("ABCDE")]
        adjacency = neighbours("A", "B", "C", line="Q1") + neighbours("D", "E", line="Q1")
        source = data(stations, adjacency, [], [item("Q1", "呉線")])
        found, _ = lines.derive(source)
        self.assertEqual(lines.pieces(found[0]), 2)
        found, _ = lines.derive(source, rules=line_rules.Rules(main_only=frozenset({"Q1"})))
        self.assertEqual(summary(found), {"Q1-jr-east": [("A", None), ("B", None), ("C", None)]})

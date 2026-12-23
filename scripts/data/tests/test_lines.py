import io
import json
import unittest
import urllib.error
import zipfile
from itertools import pairwise

import admin
import lines
import mlit
import popular
import romaji
import shapes
import track
import transfers
import wikidata_lines

COORDS = {
    "A": (35.0, 139.0),
    "B": (35.0, 138.9),
    "C": (35.0, 138.8),
    "D": (35.0, 138.7),
    "E": (35.1, 138.8),
    "F": (35.2, 138.6),
    "G": (34.0, 130.0),
    "H": (34.0, 130.1),
}


def pairs(*names: str) -> set[frozenset]:
    return {frozenset(pair) for pair in zip(names, names[1:], strict=False)}


class CodeTests(unittest.TestCase):
    def test_codes_split_into_numbers_telegraph_and_other(self) -> None:
        self.assertEqual(lines.classify("JR-A74"), ("number", "JR-A74"))
        self.assertEqual(lines.classify("JY 14"), ("number", "JY14"))
        self.assertEqual(lines.classify("ニア"), ("telegraph", "ニア"))
        self.assertEqual(lines.classify("MI-U"), ("other", "MI-U"))
        stations = lines.with_codes(
            [{"id": "A"}, {"id": "B"}],
            [
                {"station": "A", "code": "ニア"},
                {"station": "A", "code": "ニシ"},
                {"station": "A", "code": "JR-A74"},
                {"station": "A", "code": "JR-A74"},
            ],
        )
        self.assertEqual(stations[0]["station_numbers"], ["JR-A74"])
        self.assertEqual(stations[0]["telegraph_code"], "ニア")
        self.assertEqual(stations[0]["other_codes"], ["ニシ"])
        self.assertEqual((stations[1]["station_numbers"], stations[1]["telegraph_code"]), ([], None))

    def test_line_numbers_follow_the_prefix_most_stations_share(self) -> None:
        rows = [{"station": s} for s in "ABCD"]
        codes = {
            "A": {"number": ["JR-A01", "Z9"]},
            "B": {"number": ["JR-A02"]},
            "C": {"number": ["JR-A03"]},
            "D": {"number": []},
        }
        lines.numbers_for(rows, codes)
        self.assertEqual([row["code"] for row in rows], ["JR-A01", "JR-A02", "JR-A03", None])
        lines.numbers_for(rows, codes, shinkansen=True)
        self.assertEqual([row["code"] for row in rows], [None, None, None, None])

    def test_the_most_common_prefix_wins_at_a_shared_station(self) -> None:
        rows = [{"station": s} for s in "ABCD"]
        codes = {
            "A": {"number": ["JK01", "JT01"]},
            "B": {"number": ["JK02", "JT02"]},
            "C": {"number": ["JK03", "JT03"]},
            "D": {"number": ["JT04"]},
        }
        lines.numbers_for(rows, codes)
        self.assertEqual([row["code"] for row in rows], ["JT01", "JT02", "JT03", "JT04"])


class OrderTests(unittest.TestCase):
    def order(self, edges: set[frozenset]) -> list[tuple[str, int, str | None]]:
        return [(row["station"], row["seq"], row["branch"]) for row in lines.order(edges, COORDS)]

    def test_a_straight_line_starts_at_the_end_nearest_tokyo(self) -> None:
        self.assertEqual(
            self.order(pairs("D", "C", "B", "A")), [("A", 1, None), ("B", 2, None), ("C", 3, None), ("D", 4, None)]
        )

    def test_a_skip_edge_between_express_stops_is_dropped(self) -> None:
        edges = pairs("A", "B", "C", "D") | {frozenset(("A", "C"))}
        self.assertEqual([s for s, _, _ in self.order(edges)], ["A", "B", "C", "D"])

    def test_a_branch_is_labelled_with_its_junction(self) -> None:
        edges = pairs("A", "B", "C", "D") | pairs("C", "E", "F")
        self.assertEqual(
            self.order(edges),
            [("A", 1, None), ("B", 2, None), ("C", 3, None), ("E", 4, None), ("F", 5, None), ("D", 6, "C")],
        )

    def test_a_loop_is_walked_once(self) -> None:
        edges = pairs("A", "B", "C", "E", "A")
        self.assertEqual(sorted(s for s, _, _ in self.order(edges)), ["A", "B", "C", "E"])
        self.assertEqual(self.order(edges)[0][0], "A")

    def test_neighbours_the_order_cannot_hold_are_kept_as_links(self) -> None:
        ring = pairs("A", "B", "C", "D") | pairs("B", "E", "F", "D")
        graph = lines.graph_of(ring, COORDS)
        rows = lines.order_graph(graph, COORDS)
        held = {frozenset((a["station"], b["station"])) for a, b in pairwise(rows) if a["branch"] == b["branch"]}
        held |= {frozenset((row["branch"], row["station"])) for row in rows if row["branch"]}
        found = lines.links(rows, graph)
        self.assertEqual({frozenset(pair) for pair in found}, ring - held)
        self.assertEqual(len(found), 1)

    def test_a_loop_and_a_plain_branch_leave_no_link(self) -> None:
        ring = lines.graph_of(pairs("A", "B", "C", "E", "A"), COORDS)
        self.assertEqual(lines.links(lines.order_graph(ring, COORDS), ring, loop=True), [])
        fork = lines.graph_of(pairs("A", "B", "C", "D") | pairs("C", "E", "F") | pairs("G", "H"), COORDS)
        self.assertEqual(lines.links(lines.order_graph(fork, COORDS), fork), [])

    def test_separate_pieces_are_numbered_as_parts(self) -> None:
        result = self.order(pairs("A", "B", "C") | pairs("G", "H"))
        self.assertEqual([b for _, _, b in result], [None, None, None, "part-2", "part-2"])
        self.assertEqual(lines.pieces({"stations": [{"branch": b} for _, _, b in result]}), 2)

    def test_unqualified_neighbours_use_the_only_shared_line(self) -> None:
        adjacency = [
            {"station": "A", "adjacent": "B", "line": None},
            {"station": "B", "adjacent": "C", "line": None},
            {"station": "C", "adjacent": "D", "line": "L2"},
        ]
        station_lines = [
            {"station": "A", "line": "L1"},
            {"station": "B", "line": "L1"},
            {"station": "B", "line": "L2"},
            {"station": "C", "line": "L1"},
            {"station": "C", "line": "L2"},
        ]
        edges = lines.edges_by_line(adjacency, station_lines)
        self.assertEqual(edges["L1"], {frozenset(("A", "B"))})
        self.assertEqual(edges["L2"], {frozenset(("C", "D"))})

    def test_shinkansen_lines_are_named_by_their_japanese_label(self) -> None:
        self.assertEqual(lines.kind({"name_ja": "山陽新幹線"}), "shinkansen")
        self.assertEqual(lines.kind({"name_ja": None}), "conventional")


def network() -> popular.Network:
    first = lines.graph_of(pairs("A", "B", "C"), COORDS)
    second = lines.graph_of(pairs("C", "D") | pairs("C", "E", "A"), COORDS)
    return popular.Network(
        graphs={("L1", "x"): first, ("L2", "x"): second},
        coords=COORDS,
        codes={"A": {"number": ["JR-A1", "JR-AB9"]}, "C": {"number": ["JR-A3"]}, "D": {"number": ["X4"]}},
        items={"L1": {"name_ja": "一号線", "color": None}, "L2": {"name_ja": "二号線"}, "Q9": {"color": "#0072BC"}},
    )


def definition(*sections: tuple[str, str, str], **extra) -> dict:
    return {
        "id": "demo",
        "operator": "x",
        "name_ja": "デモ線",
        "sections": [{"line": line, "from": start, "to": end} for line, start, end in sections],
        **extra,
    }


class PopularLineTests(unittest.TestCase):
    def test_sections_of_official_lines_join_into_one_popular_line(self) -> None:
        wanted = definition(("L1", "A", "C"), ("L2", "C", "D"), qid="Q9", name_en="Demo Line", number_prefix="JR-A")
        built, missing = popular.apply([], [wanted], network())
        self.assertEqual(missing, [])
        line = built[0]
        self.assertEqual(line["id"], "Q9-x")
        self.assertEqual([r["station"] for r in line["stations"]], ["A", "B", "C", "D"])
        self.assertEqual([r["code"] for r in line["stations"]], ["JR-A1", None, "JR-A3", None])
        self.assertEqual(line["official_ja"], "一号線・二号線")
        self.assertEqual((line["name_kind"], line["name_en"], line["color"]), ("popular", "Demo Line", "#0072BC"))
        self.assertEqual(line["sections"][1], {"seq": 2, "line": "L2-x", "from": "C", "to": "D"})

    def test_a_popular_line_replaces_the_wikidata_fragment_with_its_id(self) -> None:
        fragment = {"id": "Q9-x", "name_kind": "official"}
        other = {"id": "Q1-x", "name_kind": "official"}
        built, _ = popular.apply([fragment, other], [definition(("L1", "A", "C"), qid="Q9")], network())
        self.assertEqual(
            [(line["id"], line["name_kind"]) for line in built], [("Q1-x", "official"), ("Q9-x", "popular")]
        )

    def test_a_loop_ends_where_it_started(self) -> None:
        loop = definition(("L1", "A", "C"), ("L2", "C", "A"))
        built, _ = popular.apply([], [loop], network())
        self.assertEqual([r["station"] for r in built[0]["stations"]], ["A", "B", "C", "E"])
        self.assertEqual(built[0]["id"], "demo-x")
        self.assertIsNone(built[0]["stations"][0]["code"])

    def test_a_gap_is_reported_and_nothing_is_built(self) -> None:
        built, missing = popular.apply([], [definition(("L1", "A", "D"))], network())
        self.assertEqual(built, [])
        self.assertEqual(missing, [{"id": "demo", "name_ja": "デモ線", "problem": "no path from A to D on L1"}])

    def test_extra_lines_can_fill_a_section(self) -> None:
        wanted = definition(("L1", "A", "D"))
        wanted["sections"][0]["also"] = ["L2"]
        built, _ = popular.apply([], [wanted], network())
        self.assertEqual(built[0]["stations"][-1]["station"], "D")

    def test_definitions_load_from_the_json_file(self) -> None:
        loaded = popular.load()
        self.assertIsInstance(loaded, list)
        for entry in loaded:
            self.assertTrue({"id", "operator", "name_ja", "sections"} <= set(entry))


class StationDetailTests(unittest.TestCase):
    def test_romaji_follows_hepburn_with_long_vowels(self) -> None:
        cases = {
            "きょうとえき": "Kyōto-eki",
            "おおさかえき": "Ōsaka-eki",
            "しんばしえき": "Shimbashi-eki",
            "しんおおさかえき": "Shin'ōsaka-eki",
            "さっぽろえき": "Sapporo-eki",
            "はっちょうぼりえき": "Hatchōbori-eki",
            "ユニバーサルシティえき": "Yunibāsarushiti-eki",
            "ふぁみりーぱーく": "Famirīpāku",
            "えき": "Eki",
            "ん": "N",
        }
        for kana, expected in cases.items():
            self.assertEqual(romaji.romanize(kana), expected, kana)
        self.assertIsNone(romaji.romanize(None))
        self.assertIsNone(romaji.romanize("京都"))
        self.assertIsNone(romaji.romanize("   "))

    def test_a_ward_is_written_with_its_city_and_the_prefecture_is_found_by_its_suffix(self) -> None:
        ward = {"station": "Q1", "a1_ja": "下京区", "a1_en": "Shimogyō-ku", "a2_ja": "京都市", "a2_en": None}
        ward |= {"a3_ja": "京都府", "a3_en": "Kyoto Prefecture"}
        self.assertEqual(
            admin.place(ward),
            {
                "prefecture_ja": "京都府",
                "prefecture_en": "Kyoto Prefecture",
                "city_ja": "京都市下京区",
                "city_en": "Shimogyō-ku",
            },
        )
        only_prefecture = {"station": "Q2", "a1_ja": "北海道", "a1_en": "Hokkaido"}
        only_prefecture |= {"a2_ja": None, "a2_en": None, "a3_ja": None, "a3_en": None}
        self.assertEqual(admin.place(only_prefecture)["city_ja"], None)
        self.assertEqual(admin.place(only_prefecture)["prefecture_en"], "Hokkaido")
        tokyo_ward = {"station": "Q3", "a1_ja": "千代田区", "a1_en": None, "a2_ja": "東京都", "a2_en": "Tokyo"}
        tokyo_ward |= {"a3_ja": None, "a3_en": None}
        self.assertEqual(admin.place(tokyo_ward)["city_ja"], "千代田区")
        best = admin.by_station([only_prefecture | {"station": "Q9"}, ward | {"station": "Q9"}])
        self.assertEqual(best["Q9"]["city_ja"], "京都市下京区")

    def test_company_prefixes_are_dropped_from_station_names(self) -> None:
        self.assertEqual(transfers.base_name("JR東日本神田駅"), "神田")
        self.assertEqual(transfers.base_name(None), "")
        self.assertEqual(transfers.base_name_en("JR East Kanda Station"), "Kanda")

    def test_other_companies_lines_match_by_name_and_distance(self) -> None:
        stations = [
            {"id": "Q1", "name_ja": "京都駅", "lat": 34.9855, "lon": 135.7588, "parent_id": None},
            {"id": "Q2", "name_ja": "JR西日本京都駅", "lat": 34.9855, "lon": 135.7588, "parent_id": "Q1"},
            {"id": "Q3", "name_ja": "未定駅", "lat": None, "lon": None, "parent_id": None},
        ]
        others = [
            {"operator": "京都市", "line": "烏丸線", "name": "京都", "point": (34.9860, 135.7590)},
            {"operator": "京都市", "line": "烏丸線", "name": "京都", "point": (35.5, 135.7)},
        ]
        self.assertEqual(
            transfers.other_lines(stations, others),
            [{"station": "Q1", "operator_ja": "京都市", "line_ja": "烏丸線"}],
        )

    def test_line_ends_name_the_direction_except_on_a_loop(self) -> None:
        stations = {
            "A": {"name_ja": "JR西日本京都駅", "name_en": "JR West Kyōto Station"},
            "D": {"name_ja": "大阪駅", "name_en": None},
        }
        rows = [{"station": "A", "branch": None}, {"station": "D", "branch": None}]
        straight, loop = lines.with_towards(
            [{"stations": rows, "loop": False}, {"stations": rows, "loop": True}], stations
        )
        self.assertEqual(
            (straight["toward_start_ja"], straight["toward_start_en"], straight["toward_end_ja"]),
            ("京都", "Kyōto", "大阪"),
        )
        self.assertIsNone(straight["toward_end_en"])
        self.assertIsNone(loop["toward_start_ja"])
        self.assertTrue(
            lines.is_loop(
                {"stations": [{"station": s, "branch": None} for s in "ABCE"]},
                lines.graph_of(pairs("A", "B", "C", "E", "A"), COORDS),
            )
        )
        self.assertFalse(lines.is_loop({"stations": rows}, {"A": {"D"}}))


class ParentStationTests(unittest.TestCase):
    def test_a_station_split_by_company_shows_its_lines_on_the_parent(self) -> None:
        stations = {
            "P": {"parent_id": None},
            "W": {"parent_id": "P"},
            "C": {"parent_id": "P"},
            "Z": {"parent_id": "gone"},
        }
        line = {
            "id": "L-x",
            "stations": [
                {"station": "A", "branch": None, "seq": 1},
                {"station": "W", "branch": None, "seq": 2},
                {"station": "C", "branch": None, "seq": 3},
                {"station": "Z", "branch": "W", "seq": 4},
            ],
            "sections": [{"seq": 1, "line": "L-x", "from": "W", "to": "A"}],
        }
        result = lines.under_parents([line], stations, {"P", "W", "C", "Z", "A"})[0]
        self.assertEqual(
            [(r["station"], r["branch"], r["seq"]) for r in result["stations"]],
            [("A", None, 1), ("P", None, 2), ("Z", "P", 3)],
        )
        self.assertEqual(result["sections"][0]["from"], "P")


class ShapeTests(unittest.TestCase):
    def test_polyline_encoding_matches_the_reference_example(self) -> None:
        points = [(-120.2, 38.5), (-120.95, 40.7), (-126.453, 43.252)]
        self.assertEqual(shapes.encode(points), "_p~iF~ps|U_ulLnnqC_mqNvxq`@")

    def test_pieces_join_end_to_end_and_simplify(self) -> None:
        merged = shapes.merge([[(1.0, 0.0), (2.0, 0.0)], [(0.0, 0.0), (1.00001, 0.0)], [(2.0, 0.0), (2.0, 1.0)]])
        self.assertEqual(merged, [[(0.0, 0.0), (1.00001, 0.0), (2.0, 0.0), (2.0, 1.0)]])
        self.assertEqual(shapes.simplify([(0.0, 0.0), (1.0, 0.0001), (2.0, 0.0)], 0.01), [(0.0, 0.0), (2.0, 0.0)])
        self.assertEqual(
            shapes.merge([[(0.0, 0.0), (1.0, 0.0)], [(1.0, 0.0), (0.0, 0.0)]]), [[(1.0, 0.0), (0.0, 0.0), (1.0, 0.0)]]
        )

    def test_pieces_a_few_metres_apart_are_joined(self) -> None:
        joined = shapes.join([[(0.0, 0.0), (1.0, 0.0)], [(2.0, 0.0), (1.0005, 0.0)], [(5.0, 5.0), (6.0, 5.0)]])
        self.assertEqual(joined, [[(0.0, 0.0), (1.0, 0.0), (1.0005, 0.0), (2.0, 0.0)], [(5.0, 5.0), (6.0, 5.0)]])
        self.assertEqual(
            shapes.join([[(1.0, 0.0), (2.0, 0.0)], [(0.0, 0.0), (0.9995, 0.0)]]),
            [[(2.0, 0.0), (1.0, 0.0), (0.9995, 0.0), (0.0, 0.0)]],
        )

    def test_a_line_without_a_name_match_takes_the_sections_along_its_stations(self) -> None:
        line = {
            "id": "L-jr-east",
            "operator": "jr-east",
            "kind": "conventional",
            "name_ja": "埼京線",
            "stations": [{"station": "A", "branch": None}, {"station": "B", "branch": None}],
        }
        near = {
            "operator": "jr-east",
            "shinkansen": False,
            "name": "赤羽線",
            "points": [(139.0, 35.0), (138.95, 35.001)],
        }
        far = {"operator": "jr-east", "shinkansen": False, "name": "赤羽線", "points": [(139.0, 35.04), (138.9, 35.04)]}
        outside = {"operator": "jr-east", "shinkansen": False, "name": "x", "points": [(130.0, 30.0), (130.1, 30.0)]}
        other = {"operator": "jr-west", "shinkansen": False, "name": "埼京線", "points": [(139.0, 35.0), (138.9, 35.0)]}
        result = shapes.match([line], [near, far, outside, other], COORDS)
        self.assertEqual([(s["zoom"], s["match"]) for s in result], [(0, "nearby"), (10, "nearby")])
        self.assertEqual(shapes.along({**line, "stations": line["stations"][:1]}, [near], COORDS), [])
        self.assertEqual(shapes.match([{**line, "operator": "jr-kyushu"}], [near], COORDS), [])
        short = {**near, "points": [(139.0, 35.0), (138.999, 35.0)]}
        self.assertEqual(shapes.match([line], [short], COORDS), [])

    def test_a_named_line_keeps_only_the_sections_along_its_stations(self) -> None:
        line = {
            "id": "L-jr-east",
            "operator": "jr-east",
            "kind": "conventional",
            "name_ja": "東海道本線",
            "stations": [{"station": "A", "branch": None}, {"station": "B", "branch": None}],
        }
        along = {
            "operator": "jr-east",
            "shinkansen": False,
            "name": "東海道線",
            "points": [(139.0, 35.0), (138.9, 35.0)],
        }
        beyond = {
            "operator": "jr-east",
            "shinkansen": False,
            "name": "東海道線",
            "points": [(138.5, 35.0), (138.4, 35.0)],
        }
        result = shapes.match([line], [along, beyond], COORDS)
        self.assertEqual(result[1]["match"], "name")
        self.assertEqual(result[1]["polylines"], [shapes.encode(along["points"])])

    def test_a_section_between_two_branches_is_kept_as_its_own_piece(self) -> None:
        line = {
            "id": "L-jr-east",
            "operator": "jr-east",
            "kind": "conventional",
            "name_ja": "函館本線",
            "stations": [
                *({"station": sid, "branch": None} for sid in "AD"),
                *({"station": sid, "branch": "A"} for sid in "GH"),
            ],
            "links": [["D", "G"]],
        }
        coords = {"A": (35.0, 139.0), "D": (35.0, 138.7), "G": (35.2, 138.7), "H": (35.2, 139.0)}
        section = {"operator": "jr-east", "shinkansen": False, "name": "函館線"}
        main = {**section, "points": [(139.0, 35.0), (138.7, 35.0)]}
        upper = {**section, "points": [(138.7, 35.2), (139.0, 35.2)]}
        between = {**section, "points": [(138.7, 35.0), (138.7, 35.2)]}
        away = {**section, "points": [(138.7, 35.0), (138.9, 35.1)]}
        result = shapes.match([line], [main, upper, between, away], coords)[1]["polylines"]
        self.assertIn(shapes.encode(between["points"]), result)
        self.assertEqual(shapes.across(line, [main, upper, between, away], coords), [between["points"]])
        self.assertEqual(shapes.across({**line, "stations": []}, [between], coords), [])


class MlitTests(unittest.TestCase):
    def archive(self, name: str) -> bytes:
        features = [
            {
                "properties": {"N02_002": "1", "N02_003": "山陽新幹線", "N02_004": "西日本旅客鉄道"},
                "geometry": {"type": "MultiLineString", "coordinates": [[[135.0, 34.0], [135.1, 34.1]]]},
            },
            {
                "properties": {"N02_002": "4", "N02_003": "本線", "N02_004": "山陽電気鉄道"},
                "geometry": {"type": "LineString", "coordinates": [[135.0, 34.0], [135.1, 34.1]]},
            },
            {
                "properties": {"N02_002": "2", "N02_003": "山陽線", "N02_004": "西日本旅客鉄道"},
                "geometry": {"type": "Point", "coordinates": [135.0, 34.0]},
            },
        ]
        buffer = io.BytesIO()
        with zipfile.ZipFile(buffer, "w") as archive:
            archive.writestr(name, json.dumps({"features": features}))
        return buffer.getvalue()

    def test_other_companies_stations_come_from_the_station_layer(self) -> None:
        def feature(operator: str, name: str | None, geometry: dict) -> dict:
            return {"properties": {"N02_003": "烏丸線", "N02_004": operator, "N02_005": name}, "geometry": geometry}

        line = {"type": "LineString", "coordinates": [[135.0, 34.0], [135.002, 34.002]]}
        found = [
            feature("京都市", "京都", line),
            feature("西日本旅客鉄道", "京都", line),
            feature("京都市", None, line),
            feature("京都市", "四条", {"type": "Point", "coordinates": [135.0, 34.0]}),
        ]
        buffer = io.BytesIO()
        with zipfile.ZipFile(buffer, "w") as archive:
            archive.writestr("N02-25_GML/UTF-8/N02-25_Station.geojson", json.dumps({"features": found}))
        self.assertEqual(
            mlit.other_stations(buffer.getvalue()),
            [{"operator": "京都市", "line": "烏丸線", "name": "京都", "point": (34.001, 135.001)}],
        )

    def test_jr_sections_keep_operator_kind_and_points(self) -> None:
        sections = mlit.jr_sections(self.archive("N02-25_GML/UTF-8/N02-25_RailroadSection.geojson"))
        expected = {
            "operator": "jr-west",
            "shinkansen": True,
            "name": "山陽新幹線",
            "points": [(135.0, 34.0), (135.1, 34.1)],
        }
        self.assertEqual(sections, [expected])
        with self.assertRaisesRegex(ValueError, "RailroadSection"):
            mlit.jr_sections(self.archive("readme.txt"))

    def test_latest_steps_back_until_an_edition_exists(self) -> None:
        asked: list[str] = []

        def get(url: str) -> bytes:
            asked.append(url)
            if "N02-27" in url:
                raise urllib.error.HTTPError(url, 404, "missing", {}, None)
            return b"zip"

        self.assertEqual(mlit.latest(2027, get), ("N02-26", b"zip"))
        self.assertEqual(len(asked), 2)

    def test_latest_stops_on_other_errors_and_after_four_years(self) -> None:
        def broken(url: str) -> bytes:
            raise urllib.error.HTTPError(url, 500, "error", {}, None)

        with self.assertRaises(urllib.error.HTTPError):
            mlit.latest(2027, broken)

        def missing(url: str) -> bytes:
            raise urllib.error.HTTPError(url, 404, "missing", {}, None)

        with self.assertRaisesRegex(RuntimeError, "no N02 edition"):
            mlit.latest(2027, missing)


class WikidataLinesTests(unittest.TestCase):
    def test_lines_without_a_jr_operator_keep_an_empty_operator_list(self) -> None:
        bindings = [{"line": {"value": "http://www.wikidata.org/entity/Q5"}, "operators": {"value": ""}}]
        self.assertEqual(wikidata_lines.parse_lines(bindings, {})[0]["operators"], [])
        self.assertIsNone(wikidata_lines.optional_qid({"line": {"value": "_:blank"}}, "line"))


if __name__ == "__main__":
    unittest.main()


def track_station(sid: str, name: str, lon: float, **extra) -> dict:
    return {
        "id": sid,
        "name_ja": name,
        "name_en": None,
        "operators": ["jr-west"],
        "parent_id": None,
        "lat": 34.7,
        "lon": lon,
        "status": "open",
        **extra,
    }


def feature(name: str, lon: float, line: str = "片町線", operator: str = "jr-west", lat: float = 34.7) -> dict:
    return {"operator": operator, "shinkansen": False, "line": line, "name": name, "point": (lat, lon)}


TRACK = [{"operator": "jr-west", "shinkansen": False, "name": "片町線", "points": [(135.0, 34.7), (135.5, 34.7)]}]


class TrackOrderTests(unittest.TestCase):
    def data(self, stations: list[dict], adjacency: list[dict]) -> dict:
        item = {"id": "Q10", "name_ja": "片町線", "name_en": "Katamachi Line", "color": None, "operators": ["jr-west"]}
        return {
            "stations": stations,
            "codes": [],
            "adjacency": adjacency,
            "station_lines": [{"station": row["station"], "line": "Q10"} for row in adjacency],
            "line_items": [item],
        }

    def test_stations_along_the_track_fill_the_gaps_wikidata_leaves(self) -> None:
        stations = [
            track_station("S1", "木津駅", 135.4),
            track_station("S2", "祝園駅", 135.3),
            track_station("S3", "長尾駅", 135.2),
            track_station("S4", "JR西日本京橋駅", 135.1),
            track_station("S5", "遠い駅", 135.15, lat=34.8),
        ]
        adjacency = [{"station": "S1", "adjacent": "S2", "line": "Q10"}]
        features = [feature("木津", 135.4), feature("祝園", 135.3), feature("長尾", 135.2), feature("京橋", 135.1)]
        features.append(feature("遠い", 135.15, lat=34.8))
        found, missing = lines.derive(self.data(stations, adjacency), (), TRACK, features)
        self.assertEqual(missing, [])
        self.assertEqual(len(found), 1)
        rows = found[0]["stations"]
        self.assertEqual([(r["station"], r["branch"]) for r in rows], [(s, None) for s in ("S1", "S2", "S3", "S4")])
        self.assertEqual((found[0]["toward_start_ja"], found[0]["toward_end_ja"]), ("木津", "京橋"))

    def test_without_track_data_the_wikidata_pieces_stay_as_they_are(self) -> None:
        stations = [track_station("S1", "木津駅", 135.4), track_station("S2", "祝園駅", 135.3)]
        stations += [track_station("S3", "長尾駅", 135.2), track_station("S4", "京橋駅", 135.1)]
        adjacency = [
            {"station": "S1", "adjacent": "S2", "line": "Q10"},
            {"station": "S3", "adjacent": "S4", "line": "Q10"},
        ]
        found, _ = lines.derive(self.data(stations, adjacency))
        self.assertEqual(lines.pieces(found[0]), 2)

    def test_a_station_matches_by_name_company_and_distance(self) -> None:
        stations = {
            "P": track_station("P", "京都駅", 135.0),
            "W": track_station("W", "JR西日本京都駅", 135.0, parent_id="P"),
            "C": track_station("C", "JR東海京都駅", 135.0, operators=["jr-central"], parent_id="P"),
            "F": track_station("F", "京都駅", 135.1),
        }
        by_name = {"京都": ["C", "F", "P", "W"]}
        self.assertEqual(track.station_for(feature("京都", 135.0), by_name, stations, set()), "W")
        self.assertEqual(track.station_for(feature("京都", 135.0), by_name, stations, {"P"}), "P")
        central = feature("京都", 135.0, operator="jr-central")
        self.assertEqual(track.station_for(central, by_name, stations, set()), "C")
        self.assertIsNone(track.station_for(feature("京都", 135.05), by_name, stations, set()))
        self.assertIsNone(track.station_for(feature("大阪", 135.0), by_name, stations, set()))

    def test_a_track_name_picks_the_line_item_with_the_most_wikidata_links(self) -> None:
        items = {
            "Q1": {"id": "Q1", "name_ja": "東海道本線", "operators": ["jr-west", "jr-central"]},
            "Q2": {"id": "Q2", "name_ja": "東海道線", "operators": []},
            "Q3": {"id": "Q3", "name_ja": "東海道新幹線", "operators": ["jr-central"]},
            "Q4": {"id": "Q4", "name_ja": None, "operators": ["jr-west"]},
        }
        known = {("Q1", "jr-west"): pairs("A", "B", "C")}
        self.assertEqual(track.item_for(("jr-west", False, "東海道線"), items, known), "Q1")
        self.assertEqual(track.item_for(("jr-east", False, "東海道線"), items, known), "Q2")
        self.assertEqual(track.item_for(("jr-central", True, "東海道新幹線"), items, known), "Q3")
        self.assertIsNone(track.item_for(("jr-west", False, "片町線"), items, known))

    def test_stations_off_the_track_are_left_out_of_its_order(self) -> None:
        path = [[(34.7, 135.0), (34.7, 135.5)]]
        members = {"A": (34.7, 135.1), "B": (34.701, 135.3), "C": (34.75, 135.2), "D": (34.7, 135.4)}
        self.assertEqual(track.ordered(members, path), pairs("A", "B", "D"))
        self.assertEqual(track.ordered({"A": (34.7, 135.1), "Z": (36.0, 135.1)}, path), set())
        self.assertEqual(track.position((34.7, 135.0), [(34.7, 135.0), (34.7, 135.0)]), (0.0, 0.0))

    def test_jr_stations_come_from_the_station_layer_with_their_company(self) -> None:
        line = {"type": "LineString", "coordinates": [[135.0, 34.0], [135.002, 34.002]]}
        found = [
            {"properties": {"N02_002": "2", "N02_003": "片町線", "N02_004": "西日本旅客鉄道", "N02_005": "京橋"}},
            {"properties": {"N02_002": "1", "N02_003": "山陽新幹線", "N02_004": "西日本旅客鉄道", "N02_005": "新神戸"}},
            {"properties": {"N02_002": "5", "N02_003": "京阪本線", "N02_004": "京阪電気鉄道", "N02_005": "京橋"}},
        ]
        for entry in found:
            entry["geometry"] = line
        buffer = io.BytesIO()
        with zipfile.ZipFile(buffer, "w") as archive:
            archive.writestr("N02-25_GML/UTF-8/N02-25_Station.geojson", json.dumps({"features": found}))
        place = {"operator": "jr-west", "point": (34.001, 135.001), "track": [(135.0, 34.0), (135.002, 34.002)]}
        self.assertEqual(
            mlit.jr_stations(buffer.getvalue()),
            [
                {**place, "shinkansen": False, "line": "片町線", "name": "京橋"},
                {**place, "shinkansen": True, "line": "山陽新幹線", "name": "新神戸"},
            ],
        )

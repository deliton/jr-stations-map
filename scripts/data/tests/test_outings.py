import json
import tempfile
import unittest
import urllib.parse
from pathlib import Path

import nearby
import osm
import outings
import place_rules
import places
import refresh
import wikipedia

from tests import fixtures
from tests.test_places import line, spot

HOME = {"id": "S", "lat": 35.0, "lon": 135.0}
KM_NORTH = 0.009


def outing(identifier: str, name: str, category: str = "park", **fields) -> dict:
    return {
        "id": identifier,
        "name_ja": name,
        "name_en": None,
        "name_kana": None,
        "category": category,
        "article": name,
        "tier": 1,
        "founded": None,
        "lat": 35.0,
        "lon": 135.0,
    } | fields


def article(intro: str = "", *categories: str) -> dict:
    return {"intro": intro, "categories": list(categories)}


class ClosedPlaceTests(unittest.TestCase):
    def test_a_category_that_says_it_ended_closes_the_place(self) -> None:
        for category in (
            "2024年廃止の施設",
            "2000年代廃止の施設",
            "廃止された施設",
            "日本のテーマパーク (廃止)",
            "日本の遊園地 (閉園)",
            "現存しない温泉",
            "現存しない著名な木",
            "かつて存在したスキー場",
            "日本の廃墟",
        ):
            with self.subTest(category=category):
                self.assertTrue(outings.ended([category], ""))

    def test_a_category_about_something_else_that_ended_does_not(self) -> None:
        for category in (
            "現存しない日本のスケートリンク",
            "神奈川県の廃止された町・字",
            "かつての島",
            "1995年開業の施設",
        ):
            with self.subTest(category=category):
                self.assertFalse(outings.ended([category], "千秋公園は、秋田県秋田市にある公園。"))

    def test_the_definition_says_whether_the_place_still_exists(self) -> None:
        self.assertTrue(outings.ended([], "みちのく温泉は、青森県深浦町にあった温泉。2010年開業。"))
        self.assertTrue(outings.ended([], "偕楽園は、かつて札幌市に存在した公園。"))
        self.assertTrue(outings.ended([], "佐和山遊園は、彦根市に所在する未完成の遊園地である。"))
        self.assertFalse(
            outings.ended([], "白馬五竜スキー場は、白馬村にあるスキー場。かつて五竜とおみと呼ばれていた。")
        )

    def test_a_long_closure_in_the_introduction_counts(self) -> None:
        self.assertTrue(outings.ended([], "加古川温泉は温泉。2025年2月末日を持ち休館中。"))
        self.assertTrue(outings.ended([], "スノーパークはスキー場。営業休止の状態にある。"))
        self.assertFalse(outings.ended([], "遊園は遊園地。長期休園中となっていたが、2022年に再開園した。"))

    def test_closed_places_and_places_without_an_article_are_left_out(self) -> None:
        found = [outing("Q1", "緑公園"), outing("Q2", "閉園公園"), outing("Q3", "記事なし公園")]
        articles = {"緑公園": article("緑公園は公園。"), "閉園公園": article("", "2016年廃止の施設")}
        self.assertEqual([place["id"] for place in outings.checked(found, articles)], ["Q1"])


class OutingKindTests(unittest.TestCase):
    def kept(self, *found: dict, castles: tuple[dict, ...] = ()) -> list[str]:
        articles = {place["article"]: article() for place in found}
        return [place["name_ja"] for place in outings.checked(list(found), articles, list(castles))]

    def test_playgrounds_and_sports_grounds_are_not_outings(self) -> None:
        kept = self.kept(outing("Q1", "供養塚児童公園"), outing("Q2", "上尾運動公園"), outing("Q3", "日比谷公園"))
        self.assertEqual(kept, ["日比谷公園"])

    def test_a_cemetery_is_not_an_outing(self) -> None:
        self.assertEqual(self.kept(outing("Q1", "谷中霊園"), outing("Q2", "上野公園")), ["上野公園"])

    def test_basins_and_closed_springs_are_not_outings(self) -> None:
        kept = self.kept(
            outing("Q1", "桜木調節池", "nature"),
            outing("Q2", "羽黒山温泉 休館", "onsen"),
            outing("Q3", "木崎湖", "nature"),
        )
        self.assertEqual(kept, ["木崎湖"])

    def test_the_park_of_a_listed_castle_is_the_same_place(self) -> None:
        castle = {"name_ja": "上田城", "lat": 35.0, "lon": 135.001}
        far = {"name_ja": "上田城", "lat": 35.1, "lon": 135.0}
        park = outing("Q1", "上田城跡公園")
        self.assertEqual(self.kept(park, castles=(castle,)), [])
        self.assertEqual(self.kept(park, castles=(far,)), ["上田城跡公園"])
        self.assertEqual(self.kept(outing("Q2", "上田城の桜", "nature"), castles=(castle,)), ["上田城の桜"])

    def test_a_small_museum_needs_no_article(self) -> None:
        museum = outing("Q1", "郷土館", "museum", article=None, tier=outings.LAST_RESORT)
        self.assertEqual(outings.checked([museum], {}), [museum])


class OutingNameTests(unittest.TestCase):
    def test_the_reading_comes_from_the_article_only_when_it_follows_the_name(self) -> None:
        self.assertEqual(
            outings.reading("道の駅とみざわ", "道の駅とみざわ（みちのえき とみざわ）は道の駅。"), "みちのえきとみざわ"
        )
        self.assertIsNone(outings.reading("沼沢温泉", "中川温泉（なかがわおんせん）は、福島県にある温泉。"))
        self.assertIsNone(outings.reading("海遊館", "海遊館は水族館。"))

    def test_the_english_name_is_built_from_the_reading(self) -> None:
        for name, kana, english in (
            ("咲花温泉", "さきはなおんせん", "Sakihana Onsen"),
            ("星置の滝", "ほしおきのたき", "Hoshioki Falls"),
            ("与野中央公園", "よのちゅうおうこうえん", "Yono Central Park"),
            ("九頭竜スキー場", "くずりゅうスキーじょう", "Kuzuryū Ski Resort"),
            ("道の駅八千穂高原", "みちのえきやちほこうげん", "Roadside Station Yachihokōgen"),
            ("木崎湖", "きざきこ", "Lake Kizaki"),
        ):
            with self.subTest(name=name):
                self.assertEqual(outings.english_name(name, kana), english)

    def test_a_name_that_cannot_be_built_stays_empty(self) -> None:
        for name, kana in (
            ("サンリバー海水浴場", "サンリバーかいすいよくじょう"),
            ("おおい町総合公園", "おおいちょうそうごうこうえん"),
            ("大潟水と森公園", "おおがたみずともりこうえん"),
            ("泣く木", "なくき"),
            ("緑公園", None),
        ):
            with self.subTest(name=name):
                self.assertIsNone(outings.english_name(name, kana))

    def test_the_qualifier_is_not_part_of_the_name(self) -> None:
        place = outing("Q1", "日の出公園 (上富良野町)", name_en="Hinode Park (Kamifurano)", founded="1978")
        shown = outings.described(place, article("日の出公園（ひのでこうえん）は公園。"))
        self.assertEqual(
            (shown["name_ja"], shown["name_kana"], shown["name_en"], shown["founded"]),
            ("日の出公園", "ひのでこうえん", "Hinode Park", "1978"),
        )

    def test_nature_has_no_founding_year(self) -> None:
        tree = outing("Q1", "速玉のナギ", "nature", founded="1159")
        self.assertIsNone(outings.described(tree, article())["founded"])


class WikipediaTests(unittest.TestCase):
    def test_titles_are_asked_twenty_at_a_time_and_answers_are_joined(self) -> None:
        asked: list[dict] = []

        def request(url: str, data: dict | None = None) -> dict:
            query = {key: item[0] for key, item in urllib.parse.parse_qs(urllib.parse.urlparse(url).query).items()}
            asked.append(query)
            titles = query["titles"].split("|")
            if "clcontinue" in query:
                return {"query": {"pages": [{"title": titles[0], "categories": [{"title": "Category:二"}]}]}}
            pages = [{"title": t, "extract": "文", "categories": [{"title": "Category:一"}]} for t in titles]
            more = {"continue": {"clcontinue": "x", "continue": "||"}} if len(asked) == 1 else {}
            return {"query": {"pages": pages}} | more

        found = wikipedia.articles({f"P{number:02}" for number in range(25)}, request)
        self.assertEqual([len(query["titles"].split("|")) for query in asked], [20, 20, 5])
        self.assertEqual(len(found), 25)
        self.assertEqual(found["P00"], {"categories": ["一", "二"], "intro": "文"})

    def test_a_missing_article_is_not_an_answer(self) -> None:
        missing = {"query": {"pages": [{"title": "無", "missing": True}]}}
        self.assertEqual(wikipedia.articles({"無"}, lambda url, data=None: missing), {})

    def test_an_error_stops_the_refresh(self) -> None:
        with self.assertRaisesRegex(wikipedia.WikipediaError, "busy"):
            wikipedia.articles({"公園"}, lambda url, data=None: {"error": "busy"})


class FillTests(unittest.TestCase):
    def rows(
        self, found: list[dict], stations: list[dict] | None = None, lines: list[dict] | None = None
    ) -> list[dict]:
        rows = nearby.link(stations or [HOME], lines or [], found)
        return [row for row in rows if row["station_id"] == "S"]

    def test_outings_only_take_the_places_left_free(self) -> None:
        known = [spot(f"Q{100 + i}", (35.0, 135.0 + i * 0.0001)) for i in range(10)]
        more = [spot(f"Q{200 + i}", (35.0, 135.0), sitelinks=90, tier=1, category="park") for i in range(5)]
        chosen = {row["place_id"] for row in self.rows([*known, *more])}
        self.assertEqual(len(chosen), nearby.MAX_WALK)
        self.assertLessEqual({place["id"] for place in known}, chosen)

    def test_a_small_museum_shows_only_where_nothing_else_does(self) -> None:
        museum = spot("Q1", (35.001, 135.0), tier=outings.LAST_RESORT, category="museum")
        park = spot("Q2", (35.002, 135.0), tier=1, category="park")
        self.assertEqual([row["place_id"] for row in self.rows([museum])], ["Q1"])
        self.assertEqual([row["place_id"] for row in self.rows([museum, park])], ["Q2"])

    def test_a_long_walk_shows_only_where_nothing_is_close(self) -> None:
        far = spot("Q1", (35.0 + 2.9 * KM_NORTH, 135.0))
        beyond = spot("Q2", (35.0 + 3.2 * KM_NORTH, 135.0))
        close = spot("Q3", (35.0 + KM_NORTH, 135.0))
        rows = self.rows([far, beyond])
        self.assertEqual([(row["place_id"], row["walk_min"], row["stops"]) for row in rows], [("Q1", 44, None)])
        self.assertEqual([row["place_id"] for row in self.rows([far, close])], ["Q3"])

    def test_a_market_or_an_unnamed_deck_is_not_worth_a_long_walk(self) -> None:
        for name, category, close_only in (
            ("玉名魚市場", "food", True),
            ("展望デッキ", "view", True),
            ("第2展望台", "view", True),
            ("佐原PA展望台", "view", True),
            ("地球岬展望台", "view", False),
        ):
            self.assertEqual(osm.only_when_close(name, category), close_only, name)
        market = spot("Q1", (35.0 + 2 * KM_NORTH, 135.0), close_only=True)
        self.assertEqual(self.rows([market]), [])
        near = spot("Q1", (35.0 + KM_NORTH, 135.0), close_only=True)
        self.assertEqual([row["place_id"] for row in self.rows([near])], ["Q1"])

    def test_a_place_in_both_sources_is_listed_once(self) -> None:
        shop = spot("osm:way/1", (35.0 + KM_NORTH, 135.0), close_only=True, qid="Q9", category="food")
        roadside = spot("Q9", (35.0 + KM_NORTH, 135.0), tier=1, qid="Q9", category="roadside")
        self.assertEqual([row["place_id"] for row in self.rows([shop, roadside])], ["osm:way/1"])
        away = [place | {"lat": 35.0 + 2 * KM_NORTH} for place in (shop, roadside)]
        self.assertEqual([row["place_id"] for row in self.rows(away)], ["Q9"])

    def test_the_next_station_helps_a_station_with_nothing_close(self) -> None:
        stations = [HOME, {"id": "N", "lat": 35.1, "lon": 135.0}, {"id": "M", "lat": 35.2, "lon": 135.0}]
        track = [line([("S", None), ("N", None), ("M", None)])]
        small = spot("Q1", (35.1 + 0.5 * KM_NORTH, 135.0))
        second = spot("Q2", (35.2, 135.0))
        far = spot("Q3", (35.0 + 2 * KM_NORTH, 135.0))
        rows = self.rows([small, second, far], stations, track)
        self.assertEqual(
            [(row["place_id"], row["via_station_id"], row["stops"], row["rank"]) for row in rows],
            [("Q3", None, None, 1), ("Q1", "N", 1, 2)],
        )
        close = spot("Q4", (35.001, 135.0))
        self.assertEqual([row["place_id"] for row in self.rows([small, close], stations, track)], ["Q4"])

    def test_the_search_goes_far_only_from_stations_without_a_known_place(self) -> None:
        far = spot("Q1", (35.0 + 2.5 * KM_NORTH, 135.0), tier=1)
        known = spot("Q2", (35.0, 135.0))
        self.assertEqual(nearby.in_reach([HOME], [far], []), [far])
        self.assertEqual(nearby.in_reach([HOME], [far], [known]), [])


class OutingSourceTests(unittest.TestCase):
    def test_historic_sites_need_a_designation_and_small_museums_an_official_site(self) -> None:
        self.assertIn("?p wdt:P1435 ?designation", places.bar_of("historic", 1))
        self.assertIn("ja.wikipedia.org", places.bar_of("historic", 1))
        self.assertNotIn("P1435", places.bar_of("park", 1))
        self.assertIn("?p wdt:P856 ?official", places.bar_of("museum", outings.LAST_RESORT))

    def test_an_outing_never_replaces_a_known_place(self) -> None:
        known = outing("Q1", "園の全体", tier=0, parts=["Q2"])
        part = outing("Q2", "園の一部", tier=1, parts=[])
        whole = outing("Q3", "一帯", tier=1, parts=["Q1"])
        found = {place["id"]: place for place in (known, part, whole)}
        self.assertFalse(places.holds_another(known, found))
        self.assertTrue(places.holds_another(whole, found))

    def test_an_open_spring_is_listed_and_a_closed_park_is_not(self) -> None:
        new = refresh.collect(fixtures.SECTIONS, fixtures.OTHER_STATIONS, request=fixtures.fake_request)
        found = {place["id"]: place for place in new["places"]}
        self.assertEqual(
            (found["Q70010"]["name_ja"], found["Q70010"]["name_en"], found["Q70010"]["category"]),
            ("山崎温泉", "Yamazaki Onsen", "onsen"),
        )
        self.assertNotIn("Q70011", found)
        self.assertNotIn("tier", found["Q70010"])

    def test_every_hand_picked_omission_has_a_source(self) -> None:
        self.assertTrue(place_rules.load()["left_out"])
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "rules.json"
            path.write_text(json.dumps({"left_out": {"Q1": {"reason": "closed"}}}), encoding="utf-8")
            with self.assertRaisesRegex(place_rules.PlaceRulesError, "omission for Q1 has no source"):
                place_rules.load(path)

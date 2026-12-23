import json
import re
import unittest
from pathlib import Path

import outings
import place_english
import place_rules
import places
import transfers

ROOT = Path(__file__).resolve().parents[3]


def place(category: str = "temple", **fields) -> dict:
    base = {"id": "Q1", "category": category, "name_ja": "東光寺", "name_en": None, "name_kana": None, "article": None}
    base |= {"summary_ja": None, "summary_en": None, "founded": None, "lat": 35.0, "lon": 135.0, "tier": 0}
    return base | fields


class KnownPlaceTests(unittest.TestCase):
    def test_a_closed_museum_is_left_out_and_a_ruined_castle_stays(self) -> None:
        articles = {"館": {"categories": ["2020年廃止の博物館"], "intro": "館は、大阪市にあった博物館。"}}
        found = outings.known(
            [place("museum", id="Q1", article="館"), place("castle", id="Q2", article="館", name_ja="岡城")], articles
        )
        self.assertEqual([one["id"] for one in found], ["Q2"])

    def test_a_museum_known_to_be_open_stays_whatever_its_article_says(self) -> None:
        articles = {"館": {"categories": ["2013年廃止の博物館"], "intro": ""}}
        found = outings.known([place("museum", article="館")], articles, frozenset({"Q1"}))
        self.assertEqual(len(found), 1)

    def test_the_wikipedia_label_leaves_the_name_and_the_reading_gives_the_english(self) -> None:
        articles = {"寺": {"categories": [], "intro": "東光寺（とうこうじ）は、山梨県にある寺院。"}}
        found = outings.known([place(name_ja="東光寺 (甲府市)", article="寺")], articles)[0]
        self.assertEqual((found["name_ja"], found["name_kana"]), ("東光寺", "とうこうじ"))
        self.assertEqual(found["name_en"], "Tōkō-ji Temple")

    def test_a_name_in_latin_letters_is_its_own_english(self) -> None:
        self.assertEqual(outings.known([place("view", name_ja="Swan viewpoint")], {})[0]["name_en"], "Swan viewpoint")

    def test_only_places_that_need_an_article_ask_for_it(self) -> None:
        self.assertTrue(outings.needs_article(place("museum", name_en="A Museum")))
        self.assertTrue(outings.needs_article(place()))
        self.assertFalse(outings.needs_article(place(name_en="Tōkō-ji Temple")))

    def test_endings_of_temples_shrines_and_castles(self) -> None:
        cases = {
            ("清水寺", "きよみずでら"): "Kiyomizu-dera Temple",
            ("地蔵院", "じぞういん"): "Jizō-in Temple",
            ("杉崎廃寺", "すぎさきはいじ"): "Sugisaki Temple Site",
            ("久木神社", "ひさぎじんじゃ"): "Hisagi Shrine",
            ("寺尾城", "てらおじょう"): "Terao Castle",
        }
        for (name, kana), english in cases.items():
            with self.subTest(name=name):
                self.assertEqual(outings.english_name(name, kana), english)


class PlaceRuleTests(unittest.TestCase):
    def test_a_correction_moves_a_place_without_touching_its_year(self) -> None:
        moved = place_rules.corrected(place(), {"lat": 34.3, "lon": 134.0, "source": "https://example.org"})
        self.assertEqual((moved["lat"], moved["lon"]), (34.3, 134.0))
        self.assertNotIn("founded_source", moved)

    def test_an_english_name_is_used_only_while_the_place_keeps_its_name(self) -> None:
        english = {"Q1": {"name_ja": "東光寺", "name_en": "Tōkō-ji Temple"}}
        found = place_rules.named([place(), place(name_ja="別の寺")], english)
        self.assertEqual([one["name_en"] for one in found], ["Tōkō-ji Temple", None])

    def test_the_city_is_the_one_the_point_is_in(self) -> None:
        city = {"prefecture_ja": "福岡県", "prefecture_en": "Fukuoka Prefecture"}
        city |= {"city_ja": "福岡市博多区", "city_en": "Hakata-ku, Fukuoka"}
        shrine = place("shrine", summary_ja="福岡県福岡市博多区にある神社")
        found = places.with_city([shrine, place(id="Q2")], lambda points: {"Q1": city} if "Q1" in points else {})
        self.assertEqual((found[0]["city_ja"], found[0]["city_en"]), ("福岡市博多区", "Hakata-ku, Fukuoka"))
        self.assertEqual(found[0]["summary_en"], "Shinto shrine in Hakata-ku, Fukuoka")
        self.assertIsNone(found[1]["city_ja"])


class EnglishSummaryTests(unittest.TestCase):
    def test_the_kind_follows_the_japanese(self) -> None:
        cases = {
            ("temple", "愛知県大府市の曹洞宗寺院"): "Sōtō Zen temple",
            ("temple", "鹿児島県日置市にあった寺院跡"): "Site of a former temple",
            ("castle", "肥前国にあった日本の城"): "Site of a former castle",
            ("castle", "長野県栄村にある日本の城"): "Castle",
            ("museum", "東京都北区にある渋沢栄一に関する博物館"): "Museum",
            ("museum", "兵庫県西宮市の博物館"): "Museum",
            ("park", "松島町の公園"): "Park",
            ("nature", "千葉県にある松"): "Notable tree",
            ("food", "神奈川県横浜市中区のジャズ喫茶"): "Café",
            ("food", "東京都の食堂"): "Place to eat",
        }
        for (category, summary), kind in cases.items():
            with self.subTest(summary=summary):
                self.assertEqual(place_english.kind(place(category, summary_ja=summary)), kind)

    def test_the_prefecture_is_not_said_twice(self) -> None:
        self.assertEqual(place_english.where("Naka-ku, Hiroshima", "Hiroshima Prefecture"), "Naka-ku, Hiroshima")
        self.assertEqual(place_english.where("Akashi", "Hyōgo Prefecture"), "Akashi, Hyōgo Prefecture")
        self.assertEqual(place_english.where(None, None), "")

    def test_a_summary_someone_wrote_is_kept(self) -> None:
        written = place(summary_ja="寺院", summary_en="A temple", city_en=None)
        self.assertEqual(place_english.summary(written, None), "A temple")
        self.assertIsNone(place_english.summary(place(city_en=None), None))


class BundledPlaceTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.places = {one["id"]: one for one in json.loads((ROOT / "data" / "places.json").read_text(encoding="utf-8"))}
        cls.rules = place_rules.load()

    def test_every_place_has_the_municipality_it_stands_in(self) -> None:
        wrong = [
            (one["name_ja"], one["city_ja"])
            for one in self.places.values()
            if not one["city_ja"] or not re.search(r"[市区町村]$", one["city_ja"])
        ]
        self.assertEqual(wrong, [])

    def test_no_name_carries_the_label_of_its_article(self) -> None:
        labelled = [
            one["name_ja"]
            for one in self.places.values()
            if transfers.QUALIFIER.search(one["name_ja"]) or re.search(r" \([^()]*\)$", one["name_en"] or "")
        ]
        self.assertEqual(labelled, [])

    def test_every_summary_has_its_english(self) -> None:
        missing = [one["name_ja"] for one in self.places.values() if one["summary_ja"] and not one["summary_en"]]
        self.assertEqual(missing, [])

    def test_places_that_closed_are_gone_and_the_moved_ones_stand_where_they_are(self) -> None:
        self.assertEqual([item for item in self.rules["left_out"] if item in self.places], [])
        closed = ("Q10882995", "Q1057482", "Q11453087", "Q11501293", "Q11508476", "Q104575526", "Q5878014")
        self.assertEqual([item for item in closed if item in self.places], [])
        for item, rule in self.rules["corrections"].items():
            for field in set(rule) & set(place_rules.FIELDS) & set(self.places.get(item, {})):
                with self.subTest(place=rule["name_ja"], field=field):
                    self.assertEqual(self.places[item][field], rule[field])

    def test_most_places_have_an_english_name(self) -> None:
        missing = [one["name_ja"] for one in self.places.values() if not one["name_en"]]
        self.assertLess(len(missing), 130)


if __name__ == "__main__":
    unittest.main()

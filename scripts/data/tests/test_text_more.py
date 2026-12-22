import json
import tempfile
import unittest
from pathlib import Path
from unittest import mock

import place_text
import text_ai
import text_more
import text_run
import text_sources
import text_story

from tests import text_fixtures as fx

HARBOR = "駅の南に港があり、通勤客が多い。"
CITY = "1919年（大正8年）11月1日：市制を施行し西市となる。"
TOWN_SYSTEM = "1889年（明治22年）4月1日：町村制の施行により西町が成立。"
BUILDING = "令和元年（2019年）5月1日：新しい駅ビルが完成。"

STORY_REPLY = {
    "title": {"text": "港のある西市", "quotes": [HARBOR, CITY], "source": "S1"},
    "intro": {"text": "西駅の南には港があり、西市は1919年に市制を施行した。", "quotes": [HARBOR, CITY]},
    "today": {"text": "西駅の南には港があり、通勤客が多い。", "quotes": [HARBOR]},
    "glossary": [
        {
            "term": "複々線",
            "text": "線路が4本並ぶ区間のことである。",
            "quotes": ["複々線とは、線路が4本並ぶ区間のことである。"],
            "source": "S1",
        },
        {
            "term": "町村制",
            "text": "町村制の施行により西町が成立した。",
            "quotes": [TOWN_SYSTEM],
            "source": "S2",
        },
        {"term": "港", "text": "空港のことである。", "quotes": [HARBOR], "source": "S1"},
    ],
    "building": {"year": 2019, "quote": BUILDING},
}

STORY_EN = {
    "title": "A harbor south of the station",
    "intro": "There is a harbor south of Nishi Station, and Nishi became a city in 1919.",
    "today": "There is a harbor south of Nishi Station, with many commuters.",
    "glossary": [{"term": "town and village system", "text": "The system under which the town was formed."}],
    "romanized": [],
}

REPLIES = {
    "Q7-story": STORY_REPLY,
    "Q7-story-en": STORY_EN,
    "Q7-retranslate": {
        "items": ["Nishi Station is a station in Nishi.", "The station opens on a private railway."],
        "romanized": [],
    },
    "Q93-titles": {"titles": ["西町の成立", "西港の祭り"]},
    "Q93-titles-en": {"items": ["Nishi is formed", "A festival at the harbor"], "romanized": []},
    "Q93-retranslate": {"items": ["Nishi becomes a city."], "romanized": []},
    "Q93-place": {
        "history": [
            {"text": "1889年に町村制の施行により西町が成立した。", "quotes": [TOWN_SYSTEM], "source": "S1"},
            {"text": "資料にない話である。", "quotes": ["どこにもない文である。"], "source": "S1"},
        ]
    },
    "Q93-place-en": {"items": ["In 1889 the town of Nishi is formed under the new town system."], "romanized": []},
}

PLACES = [
    {"id": "Q93", "qid": "Q93", "name_ja": "西市", "name_en": "Nishi"},
    {"id": "osm:node/1", "qid": "Q93", "name_ja": "西市", "name_en": None},
    {"id": "Q92", "qid": "Q92", "name_ja": "無名寺", "name_en": None},
    {"id": "osm:node/2", "qid": None, "name_ja": "食堂", "name_en": None},
]


def write_replies(folder: Path, replies: dict) -> None:
    folder.mkdir(parents=True, exist_ok=True)
    for name, reply in replies.items():
        (folder / f"{name}.json").write_text(json.dumps(reply, ensure_ascii=False), encoding="utf-8")


class MoreTextRunTests(unittest.TestCase):
    def setUp(self) -> None:
        self.folder = tempfile.TemporaryDirectory()
        self.root = Path(self.folder.name)
        data = self.root / "data"
        data.mkdir()
        (data / "stations.json").write_text(json.dumps(fx.STATIONS), encoding="utf-8")
        (data / "lines.json").write_text(json.dumps(fx.LINES), encoding="utf-8")
        (data / "places.json").write_text(json.dumps(PLACES, ensure_ascii=False), encoding="utf-8")
        links = [{"station_id": "Q7", "place_id": place_id} for place_id in ("osm:node/1", "Q92")]
        (data / "station_places.json").write_text(json.dumps(links), encoding="utf-8")
        self.replies = self.root / "replies"
        fx.write_replies(self.replies)
        write_replies(self.replies, REPLIES)
        text_run.run(
            self.text_args("--stations", "Q7", "--mode", "replay", "--replies", str(self.replies)), fx.fake_request
        )

    def tearDown(self) -> None:
        self.folder.cleanup()

    def common(self) -> list[str]:
        return ["--data", str(self.root / "data"), "--out", str(self.root / "out"), "--today", "2026-12-21"]

    def text_args(self, *extra: str):
        return text_run.parse([*self.common(), "--report", str(self.root / "build" / "text.md"), *extra])

    def args(self, *extra: str):
        return text_more.parse([*self.common(), "--report", str(self.root / "build" / "more.md"), *extra])

    def read(self, kind: str, name: str) -> dict:
        return json.loads((self.root / "out" / kind / f"{name}.json").read_text(encoding="utf-8"))

    def report(self) -> str:
        return (self.root / "build" / "more.md").read_text(encoding="utf-8")

    def replay(self) -> None:
        argv = ["--stations", "Q7", "--mode", "replay", "--replies", str(self.replies)]
        text_more.run(self.args(*argv), fx.fake_request)

    def test_dry_run_estimates_the_calls_and_writes_the_reading_only(self) -> None:
        text_more.run(self.args("--stations", "Q7"), fx.fake_request)
        station = self.read("stations", "Q7")
        self.assertEqual(station["kana"], {"name_ja": "西駅", "kana": "にしえき"})
        self.assertNotIn("story", station)
        self.assertNotIn("titles_version", self.read("towns", "Q93"))
        self.assertFalse((self.root / "out" / "places").exists())
        report = self.report()
        self.assertIn("| station | 1 | 2 |", report)
        self.assertIn("| town | 1 | 2 |", report)
        self.assertIn("| place | 1 | 1 |", report)
        self.assertIn("dry-run 1", report)

    def test_replay_writes_story_titles_english_and_place_history(self) -> None:
        self.replay()
        station = self.read("stations", "Q7")
        story = station["story"]
        self.assertEqual(story["title"]["ja"], "港のある西市")
        self.assertEqual(story["title"]["en"], "A harbor south of the station")
        self.assertEqual(story["title"]["sources"], ["S1", "S2"])
        self.assertEqual(story["today"]["sources"], ["S1"])
        self.assertEqual([term["term_ja"] for term in story["glossary"]], ["町村制"])
        self.assertEqual(story["glossary"][0]["term_en"], "town and village system")
        self.assertEqual(story["building"], {"year": 2019, "quote": BUILDING, "source": "S1"})
        self.assertEqual(story["extra_sources"][0]["title"], "西市")
        self.assertNotIn("text", story["extra_sources"][0])
        self.assertEqual(
            [item["reason"] for item in story["dropped"]],
            ["term already in the glossary", "text not supported by quote"],
        )
        self.assertEqual(station["timeline"][0]["en"], "The station opens on a private railway.")
        self.assertEqual(station["about"]["en"], "Nishi Station is a station in Nishi.")
        self.assertEqual(station["retranslated"], text_story.RETRANSLATE_VERSION)
        town = self.read("towns", "Q93")
        self.assertEqual([item["title_ja"] for item in town["highlights"]], ["西町の成立", "西港の祭り"])
        self.assertEqual(
            [item["title_en"] for item in town["highlights"]], ["Nishi is formed", "A festival at the harbor"]
        )
        self.assertEqual(town["timeline"][0]["en"], "Nishi becomes a city.")
        place = self.read("places", "Q93")
        self.assertEqual(place["status"], "ai")
        self.assertEqual(len(place["history"]), 1)
        self.assertEqual(place["history"][0]["en"], "In 1889 the town of Nishi is formed under the new town system.")
        self.assertEqual(place["dropped"][0]["reason"], "quote not in source")
        self.assertEqual(place["prompt_version"], place_text.PLACE_VERSION)
        self.assertFalse((self.root / "out" / "places" / "Q92.json").exists())

    def test_a_second_run_calls_nothing(self) -> None:
        self.replay()
        before = self.read("stations", "Q7")
        with mock.patch.object(
            text_run, "make_model", return_value=text_run.text_model.ReplayModel(self.root / "none")
        ):
            text_more.run(self.args("--stations", "Q7", "--mode", "live", "--max-usd", "0"), fx.fake_request)
        self.assertEqual(self.read("stations", "Q7"), before)
        self.assertIn("unchanged 1", self.report())
        self.assertIn("needs: $0.00", self.report())

    def test_calls_stop_once_the_measured_usage_reaches_the_budget(self) -> None:
        replay = text_run.text_model.ReplayModel(self.replies)
        replay.usage = {"input_tokens": 10_000_000, "output_tokens": 0}
        with mock.patch.object(text_run, "make_model", return_value=replay):
            text_more.run(self.args("--stations", "Q7", "--mode", "live", "--max-usd", "0.9"), fx.fake_request)
        self.assertIn("--max-usd reached", self.report())
        self.assertNotIn("story", self.read("stations", "Q7"))

    def test_live_mode_stops_above_the_budget(self) -> None:
        with self.assertRaisesRegex(SystemExit, "above --max-usd"):
            text_more.run(self.args("--mode", "live", "--max-usd", "0"), fx.fake_request)

    def test_a_record_older_than_its_article_is_skipped(self) -> None:
        path = self.root / "out" / "stations" / "Q7.json"
        record = json.loads(path.read_text(encoding="utf-8"))
        record["sources"][0]["revision"] = 1
        path.write_text(json.dumps(record, ensure_ascii=False), encoding="utf-8")
        text_more.run(self.args("--stations", "Q7", "--parts", "stations"), fx.fake_request)
        self.assertIn("older than the article", self.report())
        self.assertNotIn("kana", self.read("stations", "Q7"))

    def test_parts_and_place_ids_limit_the_run(self) -> None:
        text_more.run(self.args("--parts", "places", "--place-ids", "Q92"), fx.fake_request)
        self.assertNotIn("| station |", self.report())
        self.assertNotIn("| place |", self.report())
        with mock.patch("builtins.print") as printed, mock.patch.object(text_sources, "request_json", fx.fake_request):
            text_more.main([*self.common(), "--parts", "towns"])
        self.assertIn("| town | 1 | 2 |", printed.call_args[0][0])

    def test_station_ids_limit_the_towns_to_theirs(self) -> None:
        text_more.run(self.args("--stations", "Q8", "--parts", "towns"), fx.fake_request)
        self.assertNotIn("| town |", self.report())

    def test_station_ids_limit_the_places_to_their_links(self) -> None:
        self.assertEqual(text_more.place_filter(text_more.parse(["--stations", "Q7"])), [])
        args = text_more.parse([*self.common(), "--stations", "Q7"])
        self.assertEqual(text_more.place_filter(args), ["Q92", "osm:node/1"])
        self.assertEqual([place["id"] for place in text_more.pick_places(args.data, ["osm:node/1"])], ["Q93"])
        self.assertIsNone(text_more.place_filter(text_more.parse(self.common())))

    def test_a_place_with_bad_english_is_translated_again(self) -> None:
        self.replay()
        path = self.root / "out" / "places" / "Q93.json"
        record = json.loads(path.read_text(encoding="utf-8"))
        record["history"][0]["en"] = "Nishi-shi is formed."
        record.pop("retranslated", None)
        path.write_text(json.dumps(record, ensure_ascii=False), encoding="utf-8")
        text_more.run(self.args("--parts", "places", "--place-ids", "Q93"), fx.fake_request)
        self.assertIn("| place | 1 | 1 |", self.report())
        write_replies(self.replies, {"Q93-retranslate": {"items": ["Nishi is formed."], "romanized": []}})
        text_more.run(
            self.args("--parts", "places", "--place-ids", "Q93", "--mode", "replay", "--replies", str(self.replies)),
            fx.fake_request,
        )
        self.assertEqual(self.read("places", "Q93")["history"][0]["en"], "Nishi is formed.")

    def test_a_failed_retranslation_keeps_english_that_had_no_problem(self) -> None:
        self.replay()
        path = self.root / "out" / "places" / "Q93.json"
        record = json.loads(path.read_text(encoding="utf-8"))
        record["history"][0]["en"] = "Nishi is formed."
        record["history"].append(dict(record["history"][0], en="Nishi-shi grows."))
        record.pop("retranslated", None)
        plan = {"items": [*text_story.missing_items(record), (record["history"][0], "en", record["history"][0]["ja"])]}
        plan |= {"texts": [ja for _, _, ja in plan["items"]], "names": {}, "request": {}}
        model = mock.Mock()
        model.complete.return_value = {"items": ["", ""], "romanized": []}
        text_more.apply_retranslation(record, plan, model, {"today": "2026-12-22"}, [])
        self.assertEqual(record["history"][0]["en"], "Nishi is formed.")
        self.assertIsNone(record["history"][1]["en"])

    def test_the_budget_stops_before_the_next_call(self) -> None:
        model = mock.Mock(usage={"input_tokens": 0, "output_tokens": 0})
        model.complete.return_value = {"ok": True}
        budget = text_more.Budget(model, 1.0)
        self.assertEqual(budget.complete("a", {}), {"ok": True})
        model.usage = {"input_tokens": 10_000_000, "output_tokens": 0}
        with self.assertRaises(text_more.BudgetReached):
            budget.complete("b", {})
        self.assertEqual(model.complete.call_count, 1)

    def test_a_failing_job_is_reported(self) -> None:
        with mock.patch.object(place_text, "collect", side_effect=OSError("offline")):
            text_more.run(self.args("--parts", "places"), fx.fake_request)
        self.assertIn("Q93: OSError: offline", self.report())


class StoryCheckTests(unittest.TestCase):
    def setUp(self) -> None:
        self.sources = text_sources.collect("Q7", fx.fake_request)
        self.checker = text_story.StoryChecker(self.sources, "西", "西駅", ["複々線"])

    def test_today_must_come_from_the_station_article(self) -> None:
        item = {"text": "西市は1919年に市制を施行した。", "quotes": [CITY]}
        self.assertEqual(self.checker.today(item), "quote not in source")
        self.assertIsNone(self.checker.intro(item))
        self.assertEqual(
            self.checker.title({"text": "同市の歴史", "quotes": [CITY]}),
            "text starts with a reference to a subject it does not name",
        )
        self.assertEqual(self.checker.title({"text": "長" * 31, "quotes": [CITY]}), "text empty or too long")

    def test_today_stops_at_the_municipality(self) -> None:
        item = {"text": "駅は西市大字西2丁目にある。", "quotes": [CITY]}
        self.assertEqual(self.checker.today(item), "address below the municipality")

    def test_english_with_era_names_suffixes_or_a_station_name_is_rejected(self) -> None:
        labels = {"北条駅": "Kitajō Station", "北条": "Kitajō", "西市": "Nishi", "西駅": "Nishi Station", "西": "Nishi"}
        shorts = text_story.short_labels(labels)
        self.assertEqual(shorts, {"北条": "Kitajō"})
        self.assertEqual(text_story.english_problem("明治22年", "In Meiji 22 it opened."), "era name in English")
        self.assertEqual(text_story.english_problem("西市", "Nishi-shi grew."), "municipality suffix in English")
        self.assertIsNone(text_story.english_problem("1889年", "In 1889 (Meiji era) it opened."))
        clan = [({"ja": "北条氏の城", "en": "The Kitajō clan castle"}, "en", "北条氏の城")]
        self.assertEqual(text_story.retry_reasons(clan, shorts), ["station name used for another place"])
        self.assertIsNone(text_story.retry_reason("北条駅が開業", "Kitajō Station opened", shorts))
        self.assertIsNone(text_story.retry_reason("北条氏", None, shorts))
        self.assertEqual(text_story.missing_items({"about": clan[0][0]}, shorts), clan)
        self.assertEqual(text_story.missing_items({"about": clan[0][0]}), [])

    def test_names_for_translation_skip_station_labels_and_suffixes(self) -> None:
        labels = {"北条駅": "Kitajō Station", "北条": "Kitajō", "西": "Nishi"}
        self.assertEqual(
            text_story.contextual_labels(["北条氏の城"], labels), {"北条駅": "Kitajō Station", "西": "Nishi"}
        )
        self.assertEqual(text_story.contextual_labels(["北条駅の前"], labels), labels)
        area = {"id": "S2", "labels": {"西市": "Nishi-shi", "東区": "Higashi-ku"}}
        self.assertEqual(text_story.plain_area_labels(area)["labels"], {"西市": "Nishi", "東区": "Higashi Ward"})
        station = {"id": "S1", "labels": {"西市": "Nishi-shi"}}
        self.assertEqual(text_story.plain_area_labels(station), station)

    def test_station_only_names_are_hidden_from_the_model_but_accepted_in_the_english(self) -> None:
        labels = {"上郡駅": "Kamigōri Station", "上郡": "Kamigōri"}
        names = text_story.name_table(["上郡の町が栄えた。"], [], labels)
        self.assertTrue(names["上郡"]["hidden"])
        self.assertEqual(text_story.visible_names(names), [])
        english = text_story.checked_list(
            ["上郡の町が栄えた。"], {"items": ["Kamigōri prospered."], "romanized": []}, names, []
        )
        self.assertEqual(english, ["Kamigōri prospered."])
        shown = text_story.name_table(["上郡駅が開業した。"], [], labels)
        self.assertNotIn("hidden", shown["上郡"])

    def test_text_the_font_cannot_draw_is_rejected(self) -> None:
        item = {"text": "駅舎は2022年に리ニューアルされた。", "quotes": [CITY]}
        self.assertEqual(self.checker.intro(item), "character the app's font cannot draw")

    def test_building_year_needs_a_building_quote_with_that_year(self) -> None:
        self.assertEqual(self.checker.building({"year": 0, "quote": ""}), "no year")
        self.assertEqual(
            self.checker.building({"year": 1972, "quote": "1972年（昭和47年）3月15日：新幹線の駅が開業。"}),
            "quote is not about the station building",
        )
        self.assertEqual(self.checker.building({"year": 2018, "quote": BUILDING}), "year not in quote")
        self.assertEqual(
            self.checker.building({"year": 2019, "quote": "存在しない駅舎が完成した文。"}), "quote not in source"
        )
        self.assertIsNone(self.checker.building({"year": 2019, "quote": BUILDING}))
        dropped: list[dict] = []
        self.assertIsNone(text_story.checked_building({"building": {"year": 0, "quote": ""}}, self.checker, dropped))
        self.assertIsNone(
            text_story.checked_building({"building": {"year": 2018, "quote": BUILDING}}, self.checker, dropped)
        )
        self.assertEqual(dropped[0]["kind"], "building")

    def test_glossary_room_and_limit(self) -> None:
        self.assertEqual(text_story.room_for([{}] * 7), 0)
        self.assertIn("最大4件", text_story.story_request("西駅", self.sources, [{"term_ja": "複々線"}] * 2)["system"])
        dropped: list[dict] = []
        kept = text_story.story_terms(STORY_REPLY, self.checker, 0, dropped)
        self.assertEqual(kept, [])
        self.assertIn("over the limit", [item["reason"] for item in dropped])

    def test_a_story_translation_that_does_not_match(self) -> None:
        story, _ = text_story.validate_story(STORY_REPLY, self.checker, 6)
        self.assertEqual(text_story.story_problem(story, STORY_EN | {"title": ""}), "title missing")
        self.assertEqual(text_story.story_problem(story, STORY_EN | {"glossary": []}), "glossary count differs")
        merged = text_story.merge_story(story, None, {}, self.sources)
        self.assertIsNone(merged["title"]["en"])
        self.assertEqual({term["term_en"] for term in merged["glossary"]}, {None})
        empty, _ = text_story.validate_story({}, self.checker, 6)
        self.assertEqual(empty, {"title": None, "intro": None, "today": None, "glossary": [], "building": None})


class TitleAndReadingTests(unittest.TestCase):
    def test_titles_must_use_the_words_of_their_text(self) -> None:
        highlights = [{"ja": "1960年に西港で大きな祭りが始まった。"}, {"ja": "1889年に西町が成立した。"}]
        titles, dropped = text_story.checked_titles(highlights, ["西港の祭り", "東京の大火事"])
        self.assertEqual(titles, ["西港の祭り", None])
        self.assertEqual(dropped[0]["reason"], "title not supported by its text")
        titles, dropped = text_story.checked_titles(highlights, ["西港の祭り"])
        self.assertEqual((titles, dropped[0]["reason"]), ([None, None], "title count differs"))
        self.assertEqual(text_story.title_problem("", "x"), "title empty or too long")
        self.assertEqual(
            text_story.title_problem("同町の成立", "同町が成立した。"),
            "title starts with a reference to a subject it does not name",
        )

    def test_a_list_translation_with_the_wrong_count_is_left_out(self) -> None:
        self.assertEqual(text_story.checked_list(["a", "b"], {"items": ["x"], "romanized": []}, {}, []), [None, None])
        self.assertEqual(text_story.checked_list(["a"], {"items": [" "], "romanized": []}, {}, []), [None])
        self.assertEqual(text_story.checked_list(["a"], {"items": ["西"], "romanized": []}, {}, []), [None])

    def test_station_reading_comes_from_the_article_title(self) -> None:
        sources = text_sources.collect("Q7", fx.fake_request)
        self.assertEqual(text_story.station_reading("西駅", sources), {"name_ja": "西駅", "kana": "にしえき"})
        self.assertIsNone(text_story.station_reading("東駅", sources))
        self.assertIsNone(text_story.station_reading("西駅", sources[1:]))
        odd = [sources[0] | {"readings": {"西駅": "にし・えき"}}]
        self.assertIsNone(text_story.station_reading("西駅", odd))
        moved = [sources[0] | {"title": "西駅 (架空県)"}]
        self.assertEqual(text_story.station_reading("西駅 (架空県)", moved)["kana"], "にしえき")

    def test_missing_items_and_retry_reasons(self) -> None:
        record = {
            "about": {"ja": "紹介", "en": None},
            "timeline": [{"ja": "a", "en": "A"}, {"ja": "b", "en": None}],
            "glossary": [],
            "dropped": [
                {"kind": "timeline", "reason": "Japanese left in English"},
                {"kind": "timeline", "reason": "quote not in source"},
                {"kind": "places", "reason": "romanized name not from a source reading"},
            ],
        }
        self.assertEqual([ja for _, _, ja in text_story.missing_items(record)], ["紹介", "b"])
        record["timeline"][0]["en"] = "In Meiji 22 the line opens."
        record["highlights"] = [{"ja": "祭り", "en": "Festival", "title_ja": "祭", "title_en": None}]
        found = [(key, ja) for _, key, ja in text_story.missing_items(record)]
        self.assertEqual(found, [("en", "紹介"), ("en", "a"), ("en", "b"), ("title_en", "祭")])
        self.assertEqual(text_story.rejected_reasons(record), ["Japanese left in English"])
        request = text_story.list_translate_request(["紹介"], {}, text_story.rejected_reasons(record))
        self.assertIn("Japanese left in English", request["system"])
        self.assertNotIn("earlier translation", text_story.list_translate_request(["紹介"], {})["system"])
        self.assertIn("short heading", text_story.list_translate_request(["紹介"], {}, headings=True)["system"])


class PlaceTextTests(unittest.TestCase):
    def test_place_sources_and_checks(self) -> None:
        sources = place_text.collect("Q93", fx.fake_request)
        self.assertEqual((sources[0]["id"], sources[0]["title"]), ("S1", "西市"))
        self.assertEqual(sources[0]["labels"], {"西市": "Nishi"})
        self.assertEqual(place_text.collect("Q92", fx.fake_request), [])
        item = {"text": "1889年に町村制の施行により西町が成立した。", "quotes": [TOWN_SYSTEM], "source": "S1"}
        reply = {"history": [item, item, item | {"text": "同市が成立した。"}, item | {"text": ""}]}
        kept, dropped = place_text.validate(reply, sources, "西市")
        self.assertEqual(len(kept), 1)
        self.assertEqual(
            [entry["reason"] for entry in dropped],
            [
                "same text as another item",
                "text starts with a reference to a subject it does not name",
                "text empty or too long",
            ],
        )
        many = {"history": [item | {"text": f"{year}年に町村制の施行により西町が成立した。"} for year in range(5)]}
        with mock.patch.object(text_ai, "well_supported", return_value=True):
            self.assertEqual(len(place_text.validate(many, sources, "西市")[0]), place_text.PARAGRAPHS_MAX)
        self.assertEqual(place_text.labels_for({"name_ja": "西市", "name_en": None}), {})


if __name__ == "__main__":
    unittest.main()

import io
import json
import os
import tempfile
import types
import unittest
from pathlib import Path
from unittest import mock

import text_ai
import text_dates
import text_fix
import text_model
import text_names
import text_run
import text_sections
import text_sources
import text_weak

from tests import text_fixtures as fx


class DatesTests(unittest.TestCase):
    def test_era_years(self) -> None:
        self.assertEqual(text_dates.era_year("明治", "21"), 1888)
        self.assertEqual(text_dates.era_year("令和", "元"), 2019)
        self.assertEqual(text_dates.years_in("1888年（明治21年）と昭和47年"), {1888, 1972})

    def test_chronology_reads_both_orders_month_lines_and_checks_the_era(self) -> None:
        events = text_dates.chronology(fx.STATION_ARTICLE)
        self.assertEqual([event["year"] for event in events], [1888, 1906, 1950, 2019, 2020, 1972, 1888])
        self.assertEqual(events[1]["era"], "明治39年")
        self.assertEqual(events[1]["quote"], "12月1日：鉄道国有法により国有化。")
        self.assertFalse(events[2]["era_ok"])
        self.assertEqual(events[2]["text"], "駅舎を改築。")
        self.assertTrue(events[2]["continued"])
        self.assertTrue(events[3]["era_ok"])
        self.assertEqual(events[3]["text"], "新しい駅ビルが完成。")
        self.assertEqual((events[4]["month"], events[4]["day"], events[4]["text"]), (3, None, "東口に昇降機を設置。"))

    def test_lines_without_a_dated_entry_are_skipped(self) -> None:
        self.assertEqual(text_dates.chronology("3月1日：年がないので使わない。\n2000年代に発展した。\n1900年"), [])
        self.assertEqual(text_dates.chronology("1900年\n\n5月：月だけの項目。")[0]["month"], 5)
        joined = text_dates.chronology(
            "1900年：開\n業\n【駅周辺】\n1901年：完了。\n周辺の長い説明文がここに続いていてこれは三十文字を超える行である。"
        )
        self.assertEqual([event["text"] for event in joined], ["開業", "完了。"])
        stops = text_dates.chronology("1900年：開\n【駅周辺】\n1901年：始め\n終:わり")
        self.assertEqual([event["text"] for event in stops], ["開", "始め"])

    def test_year_context_uses_the_heading_only_when_the_quote_has_no_year(self) -> None:
        text = fx.STATION_ARTICLE
        self.assertEqual(text_dates.year_context(text, "12月1日：鉄道国有法により国有化。"), {1906})
        self.assertEqual(text_dates.year_context(text, "1972年（昭和47年）3月15日：新幹線の駅が開業。"), {1972})
        self.assertEqual(text_dates.year_context(text, "どこにもない文"), set())
        self.assertEqual(text_dates.year_context("駅前の広場", "駅前の広場"), set())

    def test_sort_date(self) -> None:
        self.assertEqual(text_dates.sort_date({"year": 1900}), (1900, 0, 0))


class SectionsTests(unittest.TestCase):
    def test_split_keeps_nested_paths(self) -> None:
        paths = [section.path for section in text_sections.split(fx.STATION_ARTICLE)]
        self.assertEqual(paths, [("冒頭",), ("歴史",), ("歴史", "年表"), ("駅周辺",), ("脚注",)])
        self.assertEqual(text_sections.split("=== 小見出し ===\n本文")[0].path, ("小見出し",))

    def test_select_skips_notes_and_stops_at_the_limit(self) -> None:
        chosen = text_sections.select(fx.STATION_ARTICLE, text_sections.STATION_SECTIONS, 10_000)
        self.assertNotIn(("脚注",), [section.path for section in chosen])
        short = text_sections.select(fx.STATION_ARTICLE, text_sections.STATION_SECTIONS, 40)
        self.assertEqual(sum(len(section.text) for section in short), 40)
        self.assertEqual(len(short), 1)
        self.assertIn("【歴史 / 年表】", text_sections.joined(chosen))


class SourcesTests(unittest.TestCase):
    def test_collect_reads_station_and_current_area_articles(self) -> None:
        sources = text_sources.collect("Q7", fx.fake_request)
        self.assertEqual([source["id"] for source in sources], ["S1", "S2"])
        station, area = sources
        self.assertEqual(station["revision"], 101)
        self.assertEqual(station["url"], "https://ja.wikipedia.org/wiki/%E8%A5%BF%E9%A7%85")
        self.assertIn("action=history", station["history_url"])
        self.assertEqual(station["license"], "CC BY-SA 4.0")
        self.assertEqual(station["sections"], ["冒頭", "歴史", "歴史 / 年表", "駅周辺"])
        self.assertEqual(area["title"], "西市")
        self.assertNotIn("海に面している", area["text"])
        self.assertEqual(station["readings"], {"西駅": "にしえき", "西城跡": "にしじょうあと"})

    def test_area_text_is_the_whole_history_section(self) -> None:
        area = text_sources.collect("Q7", fx.fake_request)[1]
        self.assertIn("市制を施行し西市となる", area["text"])
        self.assertIn("新庁舎", area["text"])
        self.assertIn("祭り", area["text"])

    def test_ward_with_history_is_used_before_its_city(self) -> None:
        self.assertEqual(text_sources.collect("Q7", fx.fake_request)[1]["title"], "西市")
        self.assertEqual(text_sources.collect("Q10", fx.fake_request)[1]["title"], "西区")
        ward = fx.page("西区", "西区は区。\n\n== 地理 ==\n平地。\n", 303)
        with mock.patch.dict(fx.PAGES, {"西区": ward}):
            self.assertEqual([source["title"] for source in text_sources.collect("Q10", fx.fake_request)], ["南駅"])
            city_above = {"Q96": fx.ENTITIES["Q96"] | {"claims": fx.located("Q92", "Q93")}}
            with mock.patch.dict(fx.ENTITIES, city_above):
                city = text_sources.collect("Q10", fx.fake_request)[1]
                self.assertEqual((city["title"], city["labels"]), ("西市", {"西市": "Nishi"}))

    def test_missing_article_gives_no_source(self) -> None:
        self.assertEqual(text_sources.collect("Q8", fx.fake_request), [])
        self.assertEqual(text_sources.collect("Q404", fx.fake_request), [])
        self.assertIsNone(text_sources.article("無い記事", fx.fake_request))
        self.assertIsNone(text_sources.source("S1", {"text": "== 地理 ==\n海"} | fx.PAGES["西駅"], ("歴史",), 100))
        empty = {"query": {"pages": []}}
        self.assertIsNone(text_sources.article("x", lambda url: empty))


class AiTests(unittest.TestCase):
    def setUp(self) -> None:
        self.sources = text_sources.collect("Q7", fx.fake_request)

    def test_rewrite_request_asks_haiku_for_json_in_japanese(self) -> None:
        request = text_ai.rewrite_request("西駅", self.sources, [{"year": 1888, "text": "開業。"}])
        self.assertEqual(request["model"], "claude-haiku-5-5")
        self.assertEqual(request["output_config"]["effort"], "low")
        self.assertEqual(request["output_config"]["format"]["type"], "json_schema")
        content = request["messages"][0]["content"]
        self.assertIn('<source id="S1" title="西駅">', content)
        self.assertIn("- 1888: 開業。", content)
        self.assertNotIn("rule_timeline", text_ai.rewrite_request("西駅", self.sources, [])["messages"][0]["content"])
        self.assertIn("常体", request["system"])

    def test_validate_keeps_only_items_backed_by_the_source(self) -> None:
        kept, dropped = text_ai.validate(fx.REWRITE_REPLY, self.sources[:1], "西")
        self.assertEqual([event["year"] for event in kept["timeline"]], [1888, 1906, 1972])
        self.assertEqual([place["name"] for place in kept["places"]], ["西城跡", "西港公園"])
        self.assertEqual([term["term"] for term in kept["glossary"]], ["複々線"])
        self.assertEqual(kept["highlights"], [])
        town, town_dropped = text_ai.validate(fx.TOWN_REPLY, self.sources[1:])
        self.assertIsNone(town["about"])
        self.assertEqual([item["text"][:5] for item in town["highlights"]], ["1889年", "1960年"])
        self.assertEqual([event["year"] for event in town["timeline"]], [1919])
        self.assertEqual(
            sorted(item["reason"] for item in town_dropped),
            ["routine local news", "town event that is not about the town's formation", "unknown source"],
        )
        reasons = sorted((item["kind"], item["reason"]) for item in dropped)
        self.assertEqual(
            reasons,
            [
                ("glossary", "no quote"),
                ("glossary", "text not supported by quote"),
                ("glossary", "unknown source"),
                ("places", "name not in quote"),
                ("places", "name not in quote"),
                ("timeline", "quote not in source"),
                ("timeline", "text not supported by quote"),
                ("timeline", "unknown source"),
                ("timeline", "unknown source"),
                ("timeline", "year not in quote"),
            ],
        )

    def test_validate_drops_bad_about_short_quotes_long_text_and_extra_items(self) -> None:
        quote = fx.REWRITE_REPLY["timeline"][0]
        reply = {
            "about": {"text": "", "quotes": []},
            "timeline": [
                quote | {"text": "あ" * 200},
                quote | {"quote": "開業。"},
                *(quote | {"text": quote["text"] + "。" * index} for index in range(14)),
                quote,
            ],
            "places": [{"name": "西港公園", "text": "江戸時代の公園。", "quotes": ["西港公園"], "source": "S1"}],
            "glossary": [],
        }
        kept, dropped = text_ai.validate(reply, self.sources)
        self.assertIsNone(kept["about"])
        self.assertEqual(len(kept["timeline"]), text_ai.TIMELINE_MAX)
        reasons = [item["reason"] for item in dropped]
        self.assertEqual(reasons.count("over the limit"), 2)
        self.assertEqual(reasons.count("same text as another item"), 1)
        self.assertIn("text empty or too long", reasons)
        self.assertIn("quote too short", reasons)
        self.assertEqual(kept["places"], [])
        checker = text_ai.Checker(self.sources, "西")
        self.assertEqual(
            checker.place({"name": "西港公園", "text": "", "quotes": ["東港公園"], "source": "S1"}),
            "quote not in source",
        )
        self.assertEqual(checker.about({"text": "紹介文。", "quotes": []}), "no quote")
        self.assertEqual(
            checker.about({"text": "紹介文。", "quotes": ["駅の南に港があり、通勤客が多い。"]}),
            "text not supported by quote",
        )
        self.assertIsNone(checker.about({"text": "駅の南に港がある。", "quotes": ["駅の南に港があり、通勤客が多い。"]}))
        self.assertEqual(text_ai.support("", [], ""), 1.0)

    def test_names_table_romanized_names_and_merge(self) -> None:
        kept, _ = text_ai.validate(fx.REWRITE_REPLY, self.sources[:1], "西")
        labels = text_names.labels(fx.STATIONS, fx.LINES)
        names = text_names.table(text_ai.ja_texts(kept), self.sources, labels)
        self.assertEqual(names["西駅"], {"ja": "西駅", "en": "Nishi Station", "kana": None})
        self.assertEqual(names["西城跡"]["kana"], "にしじょうあと")
        request = text_ai.translate_request(kept, names)
        payload = json.loads(request["messages"][0]["content"])
        self.assertIn({"ja": "西駅", "en": "Nishi Station"}, payload["names"])
        self.assertEqual(payload["text"]["timeline"][0], "架空鉄道の駅として開業する。")
        self.assertIsNone(text_ai.translation_problem(kept, fx.TRANSLATE_REPLY))
        merged = text_ai.merge(kept, fx.TRANSLATE_REPLY, names, self.sources)
        self.assertIsNone(merged["about"]["en"])
        self.assertIsNone(merged["timeline"][0]["en"])
        castle, park = merged["places"]
        self.assertEqual((castle["name_en"], castle["reading"]), ("Nishi Jōato", "にしじょうあと"))
        self.assertEqual((park["name_en"], park["reading"], park["en"]), (None, None, ""))
        self.assertEqual(merged["glossary"][0]["term_en"], "quadruple track")
        reasons = [item["reason"] for item in merged["translation_dropped"]]
        self.assertEqual(reasons, ["romanized name not from a source reading"] * 2 + ["Japanese left in English"])

    def test_english_names_follow_the_table(self) -> None:
        names = {"西駅": {"ja": "西駅", "en": "Nishi Station", "kana": None}}
        names["西城跡"] = {"ja": "西城跡", "en": None, "kana": "にしじょうあと"}
        self.assertEqual(text_ai.english_name("西駅", "nishi station", names), "Nishi Station")
        self.assertIsNone(text_ai.english_name("西駅", "West Station", names))
        self.assertIsNone(text_ai.english_name("西城跡", "Nishi Castle", names))
        self.assertIsNone(text_ai.english_name("東駅", "Higashi Station", names))
        self.assertIsNone(text_ai.english_name("西駅", " ", names))

    def test_translation_problems(self) -> None:
        kept, _ = text_ai.validate(fx.REWRITE_REPLY, self.sources[:1], "西")
        short = fx.TRANSLATE_REPLY | {"places": []}
        self.assertEqual(text_ai.translation_problem(kept, short), "places count differs")
        self.assertEqual(text_ai.translation_problem(kept, fx.TRANSLATE_REPLY | {"about": ""}), "about missing")
        dated = kept | {"timeline": [kept["timeline"][0] | {"text": "1888年に開業する。"}]}
        lost = fx.TRANSLATE_REPLY | {"timeline": ["The station opens."]}
        self.assertEqual(text_ai.translation_problem(dated, lost), "year changed in translation")
        nothing = {"about": None, "timeline": [], "places": [], "glossary": []}
        payload = json.loads(text_ai.translate_request(nothing, {})["messages"][0]["content"])
        self.assertEqual(payload["text"]["about"], "")
        empty = {"about": "", "timeline": [], "places": [], "glossary": [], "romanized": []}
        self.assertIsNone(text_ai.merge(nothing, empty)["about"])

    def test_repairs_date_prefixes_place_aliases_and_allows_section_headings(self) -> None:
        checker = text_ai.Checker(self.sources, "西")
        event = {"year": 1906, "text": "国有化される。", "quote": "1888年（明治21年）12月1日：鉄道国有法により国有化。"}
        repaired = checker.repaired("timeline", event | {"source": "S1"})
        self.assertEqual(repaired["quote"], "12月1日：鉄道国有法により国有化。")
        self.assertIsNone(checker.timeline(repaired))
        self.assertEqual(checker.repaired("glossary", {"term": "x"}), {"term": "x"})
        self.assertEqual(checker.repaired("places", {"name": "西城跡（にしじょうあと）"})["name"], "西城跡")
        self.assertIn("駅周辺", text_ai.heading_of(self.sources[0]["text"], "西港公園"))
        self.assertEqual(text_ai.heading_of("本文", "ない"), "")
        self.assertTrue(checker.supported("駅周辺の公園。", ["西港公園"]))

    def test_labels_from_wikidata_operators_and_suffixed_readings(self) -> None:
        self.assertEqual(self.sources[1]["labels"], {"西市": "Nishi"})
        self.assertEqual(self.sources[0]["labels"], {})
        operators = [
            {"id": "jr-west", "name_ja": "西日本旅客鉄道", "name_en": "JR West"},
            {"id": "x", "name_ja": "某", "name_en": "X"},
        ]
        found = text_names.labels([], [], operators)
        self.assertEqual(found["JR西日本"], "JR West")
        self.assertEqual(found["西日本旅客鉄道"], "JR West")
        self.assertTrue(text_names.same_reading("Hyōgo Prefecture", "ひょうごけん"))
        self.assertTrue(text_names.same_reading("Sanyō Akashi Station", "サンヨウアカシエキ"))
        self.assertFalse(text_names.same_reading("Hyōgo Castle", "ひょうごけん"))
        names = text_names.table(["西市の駅"], self.sources, {})
        self.assertEqual(names["西市"]["en"], "Nishi")


class NamesTests(unittest.TestCase):
    def test_romaji_follows_modified_hepburn(self) -> None:
        self.assertEqual(text_names.romaji("にしあかしえき"), "nishiakashieki")
        self.assertEqual(text_names.romaji("さっぽろ"), "sapporo")
        self.assertEqual(text_names.romaji("いっちょうめ"), "itchoume")
        self.assertEqual(text_names.romaji("キョウト"), "kyouto")
        self.assertEqual(text_names.romaji("らーめん・や"), "raamenya")

    def test_same_reading_ignores_macrons_spaces_and_long_vowels(self) -> None:
        self.assertTrue(text_names.same_reading("Yoshida Ōzuka Kofun", "よしだおうづかこふん"))
        self.assertTrue(text_names.same_reading("Shin-Ōsaka", "しんおおさか"))
        self.assertFalse(text_names.same_reading("Kitchizuka Kofun", "よしだおうづかこふん"))
        self.assertFalse(text_names.same_reading("", "にし"))

    def test_furigana_and_labels(self) -> None:
        self.assertEqual(text_names.furigana(fx.STATION_ARTICLE)["西城跡"], "にしじょうあと")
        self.assertEqual(text_names.furigana("吉田（よしだ、旧名）"), {"吉田": "よしだ"})
        labels = text_names.labels(fx.STATIONS, [{"name_ja": "新線", "name_en": "Shin\u2010Ōsaka Line"}])
        self.assertEqual(labels, {"西駅": "Nishi Station", "新線": "Shin-Ōsaka Line"})

    def test_macron_words(self) -> None:
        self.assertEqual(text_names.macron_words("Shin\u2010Ōsaka and Kōbe, plain Hirao"), {"Shin-Ōsaka", "Kōbe"})


def fake_response(stop_reason: str = "end_turn", blocks: list | None = None):
    text = types.SimpleNamespace(type="text", text='{"ok": true}')
    thinking = types.SimpleNamespace(type="thinking", thinking="")
    usage = types.SimpleNamespace(input_tokens=10, output_tokens=5)
    content = [thinking, text] if blocks is None else blocks
    return types.SimpleNamespace(stop_reason=stop_reason, content=content, usage=usage)


class AuditRulesTests(unittest.TestCase):
    def setUp(self) -> None:
        self.sources = text_sources.collect("Q7", fx.fake_request)
        self.checker = text_ai.Checker(self.sources, "西", 1888)

    def test_month_line_takes_the_year_heading_even_when_it_names_another_year(self) -> None:
        source = "2016年（平成28年）\n8月下旬：3駅を2017年（平成29年）3月に廃止する方針を伝える。"
        self.assertEqual(
            text_dates.year_context(source, "8月下旬：3駅を2017年（平成29年）3月に廃止する方針を伝える。"), {2016}
        )
        line = "1966年（昭和41年）：短期大学開校（2002年廃止）。"
        self.assertEqual(text_dates.year_context(line, line), {1966})
        prose = "駅舎は1980年に改築された。"
        self.assertEqual(text_dates.year_context(prose, prose), {1980})

    def test_support_allows_one_paraphrased_character_but_no_unsupported_digit(self) -> None:
        self.assertTrue(text_ai.well_supported("現在の駅舎に改築される", ["1988年：現駅舎に改築。"], ""))
        self.assertFalse(text_ai.well_supported("1989年に現駅舎に改築", ["1988年：現駅舎に改築。"], ""))
        self.assertFalse(text_ai.well_supported("駅舎と港を改築", ["駅舎を改築。"], ""))

    def test_source_title_counts_as_support(self) -> None:
        sources = [{"id": "S2", "title": "安曇野市", "text": "2015年（平成27年）5月7日 - 新本庁舎開庁。"}]
        checker = text_ai.Checker(sources, "有明")
        quote = "2015年（平成27年）5月7日 - 新本庁舎開庁。"
        self.assertTrue(checker.supported("安曇野市の新本庁舎が開庁する。", [quote], "S2"))
        self.assertFalse(checker.supported("安曇野市の新本庁舎が開庁する。", [quote]))

    def test_a_quote_cut_in_the_middle_is_replaced_by_its_whole_sentence(self) -> None:
        cut = "西駅（にしえき）は、架空旅客鉄道の駅である。"
        about = {"text": "西駅は架空旅客鉄道の駅である。", "quotes": [cut]}
        fixed = self.checker.repaired("about", about)
        self.assertEqual(fixed["quotes"], ["西駅（にしえき）は、架空県西市にある架空旅客鉄道の駅である。"])
        self.assertIsNone(self.checker.about(fixed))
        self.assertIsNone(text_ai.whole_sentence("短い引用", self.sources[0]["text"]))
        self.assertEqual(
            text_ai.mended(["東駅は別の駅である。とても長い文"], None), ["東駅は別の駅である。とても長い文"]
        )

    def test_text_that_starts_with_a_back_reference_is_dropped(self) -> None:
        event = {
            "year": 1972,
            "text": "同駅に新幹線が開業する。",
            "quote": "1972年（昭和47年）3月15日：新幹線の駅が開業。",
            "source": "S1",
        }
        self.assertEqual(self.checker.timeline(event), "text starts with a reference to a subject it does not name")

    def test_events_before_the_station_opened_are_dropped_unless_they_name_it(self) -> None:
        checker = text_ai.Checker(self.sources, "西", 1920)
        event = {
            "year": 1919,
            "text": "市制を施行し西市となる。",
            "quote": "1919年（大正8年）11月1日：市制を施行し西市となる。",
            "source": "S2",
        }
        self.assertEqual(checker.timeline(event), "before the station opened and not about it")
        self.assertFalse(text_ai.before_opening({"year": 1900, "quote": "当駅の前身が開設。"}, "西", 1920))
        self.assertFalse(text_ai.before_opening({"year": 1900, "quote": "西駅が開設。"}, "西駅", 1920))
        self.assertTrue(text_ai.before_opening({"year": 1900, "quote": "西市が発足。"}, "西駅", 1920))
        self.assertFalse(text_ai.before_opening({"year": 1900, "quote": "x"}, "西", None))
        station = fx.STATIONS[0] | {"opened_on": "1950-01-01"}
        job = text_run.prepare(station, fx.fake_request)
        self.assertEqual(min(event["year"] for event in job["rules"]), 1888)
        self.assertEqual(text_ai.opening_year(job["sources"], 1950), 1888)
        self.assertEqual(text_ai.opening_year([], 1950), 1950)
        self.assertEqual(text_ai.opening_year([{"id": "S1", "text": "1900年：開通。"}], None), None)
        self.assertEqual(text_run.opened_year(fx.STATIONS[0] | {"opened_on": "unknown"}), None)

    def test_town_article_feeds_the_timeline_only_with_its_formation(self) -> None:
        hall = {
            "year": 1950,
            "text": "市役所の新庁舎が完成する。",
            "quote": "1950年（昭和25年）5月1日：市役所の新庁舎が完成。",
            "source": "S2",
        }
        self.assertEqual(self.checker.timeline(hall), "town event that is not about the town's formation")
        city = hall | {
            "year": 1919,
            "text": "市制を施行し西市となる。",
            "quote": "1919年（大正8年）11月1日：市制を施行し西市となる。",
        }
        self.assertIsNone(self.checker.timeline(city))
        self.assertTrue(text_ai.town_event_ok(hall | {"source": "S1"}))
        job = text_run.prepare(fx.STATIONS[0], fx.fake_request)
        self.assertEqual({event["source"] for event in job["rules"]}, {"S1"})
        town = text_run.town_jobs([job, job])
        self.assertEqual(len(town), 1)
        self.assertEqual([event["year"] for event in town[0]["rules"]], [1889, 1919])

    def test_town_highlights_need_a_quote_and_skip_routine_news(self) -> None:
        festival = {
            "text": "1960年に西港で大きな祭りが始まった。",
            "quotes": ["1960年（昭和35年）：西駅前の西港で大きな祭りが始まる。"],
            "source": "S2",
        }
        self.assertIsNone(self.checker.highlight(festival))
        self.assertEqual(self.checker.highlight(festival | {"quotes": []}), "no quote")
        self.assertEqual(self.checker.highlight(festival | {"text": "あ" * 200}), "text empty or too long")
        self.assertEqual(
            self.checker.highlight(festival | {"text": "同年に祭りが始まった。"}),
            "text starts with a reference to a subject it does not name",
        )
        hall = {
            "text": "1950年に新庁舎が完成した。",
            "quotes": ["1950年（昭和25年）5月1日：市役所の新庁舎が完成。"],
            "source": "S2",
        }
        self.assertEqual(self.checker.highlight(hall), "routine local news")
        items = [{"quotes": ["町の話。"]}, {"quotes": ["追分の話。"]}]
        self.assertEqual(text_ai.local_first(items, "追分"), [items[1], items[0]])
        self.assertEqual(text_ai.local_first(items, "西"), items)
        ja = {"about": None, "timeline": [], "places": [], "glossary": [], "highlights": [festival]}
        en = {"about": "", "timeline": [], "places": [], "glossary": [], "highlights": []}
        self.assertEqual(text_ai.translation_problem(ja, en), "highlights count differs")

    def test_english_place_names_must_come_from_a_source(self) -> None:
        names = {
            "安平町": {"ja": "安平町", "en": "Abira", "kana": None},
            "北海道": {"ja": "北海道", "en": "Hokkaido", "kana": None},
        }
        known = text_ai.known_words(names, {"追分": "Oiwake"})
        dropped: list[dict] = []
        ok = "In Abira Town, Oiwake Town and another town merge, in Hokkaido Prefecture."
        self.assertEqual(text_ai.checked_text(ok, set(), dropped, "timeline", known), ok)
        guess = "Hayakita Town and Oiwake Town merge."
        self.assertIsNone(text_ai.checked_text(guess, set(), dropped, "timeline", known))
        self.assertIsNone(text_ai.checked_text("Hayakita merges.", set(), dropped, "timeline", None, ["Hayakita"]))
        self.assertEqual(
            [item["reason"] for item in dropped],
            ["place name not from a source", "romanized name not from a source reading"],
        )

    def test_kana_names_in_brackets_get_a_reading_from_their_own_kana(self) -> None:
        names = text_names.table(["特急「とかち」と「おおぞら」が停車する。"], [], {})
        self.assertEqual(names["とかち"], {"ja": "とかち", "en": None, "kana": "とかち"})
        self.assertEqual(names["おおぞら"]["kana"], "おおぞら")
        self.assertTrue(text_names.same_reading("Ōzora", names["おおぞら"]["kana"]))

    def test_disasters_are_not_routine_news_and_heading_years_count_as_support(self) -> None:
        self.assertTrue(text_ai.routine("2020年 - 市役所新庁舎開庁。"))
        self.assertFalse(text_ai.routine("2026年8月8日 - 県道327号の橋が土石流により流失。"))
        sources = [
            {
                "id": "S2",
                "title": "幌延町",
                "text": "1974年（昭和49年）\n9月20日 - サロベツ原野が国立公園に指定される。",
            }
        ]
        checker = text_ai.Checker(sources, "南幌延")
        park = {
            "text": "1974年にサロベツ原野が国立公園に指定される。",
            "quotes": ["9月20日 - サロベツ原野が国立公園に指定される。"],
            "source": "S2",
        }
        self.assertIsNone(checker.highlight(park))

    def test_the_station_lines_in_the_lead_count_as_support(self) -> None:
        sources = [
            {
                "id": "S1",
                "title": "泉郷駅",
                "text": "【冒頭】\n泉郷駅は、JR東日本水郡線の駅である。\n\n【歴史】\n1934年（昭和9年）12月4日：開業。",
            }
        ]
        checker = text_ai.Checker(sources, "泉郷")
        event = {
            "year": 1934,
            "text": "泉郷駅が水郡線の駅として開業する。",
            "quote": "1934年（昭和9年）12月4日：開業。",
            "source": "S1",
        }
        self.assertIsNone(checker.timeline(event))
        self.assertEqual(
            checker.timeline(event | {"text": "泉郷駅が常磐線の駅として開業する。"}), "text not supported by quote"
        )

    def test_english_with_any_japanese_script_is_dropped(self) -> None:
        dropped: list[dict] = []
        self.assertIsNone(text_ai.checked_text("A sake bar opens: 「HAMA BAR」.", set(), dropped, "timeline"))
        self.assertIsNone(text_ai.checked_text("Located in 南牟婁郡, Mie Prefecture.", set(), dropped, "about"))
        self.assertEqual(text_ai.checked_text("Two villages merge.", set(), dropped, "timeline"), "Two villages merge.")
        self.assertEqual([item["reason"] for item in dropped], ["Japanese left in English"] * 2)

    def test_name_table_has_prefectures_cities_and_station_names_without_the_suffix(self) -> None:
        stations = [
            {
                "name_ja": "姪浜駅",
                "name_en": "Meinohama Station",
                "prefecture_ja": "北海道",
                "prefecture_en": "Hokkaido Prefecture",
                "city_ja": "安平町",
                "city_en": "Abira",
            },
            {
                "name_ja": "浜駅",
                "name_en": "Hama Station",
                "prefecture_ja": "三重県",
                "prefecture_en": "Mie Prefecture",
            },
        ]
        labels = text_names.labels(stations, [])
        self.assertEqual(labels["姪浜"], "Meinohama")
        self.assertEqual(labels["北海道"], "Hokkaido")
        self.assertEqual(labels["三重県"], "Mie Prefecture")
        self.assertEqual(labels["安平町"], "Abira")
        self.assertNotIn("浜", labels)
        self.assertEqual(text_names.station_labels(stations[0]), {"北海道": "Hokkaido", "安平町": "Abira"})

    def test_review_flags_closed_and_signal_stations(self) -> None:
        closed = [
            {"id": "S1", "text": "【冒頭】\n南駅は、北町にあった本線の駅（廃駅）である。\n\n【歴史】\n2025年：廃止。"}
        ]
        signal = [{"id": "S1", "text": "【冒頭】\n西の里信号場は、本線の信号場である。"}]
        self.assertEqual(text_run.review({"name_ja": "南駅"}, closed), ["the article says this station is closed"])
        self.assertEqual(
            text_run.review({"name_ja": "西の里信号場"}, signal),
            ["the article says this is a signal station, not a passenger station"],
        )
        self.assertEqual(text_run.review({"name_ja": "西駅"}, self.sources), [])
        self.assertEqual(text_run.review({"name_ja": "西駅"}, []), [])


class RunFiveRulesTests(unittest.TestCase):
    def test_toriatsukai_counts_as_a_paraphrase_of_atsukai(self) -> None:
        self.assertTrue(text_ai.well_supported("荷物の取扱いが廃止される", ["荷物の扱いを廃止。"], ""))

    def test_a_city_that_is_established_is_a_formation_event(self) -> None:
        event = {"year": 1933, "quote": "4月1日に牡鹿郡石巻町を廃して石巻市が成立した。", "source": "S2"}
        self.assertTrue(text_ai.town_event_ok(event))

    def test_planning_of_the_station_is_kept_before_it_opened(self) -> None:
        plan = {"year": 2014, "quote": "2014年（平成26年）6月3日：JR東日本が新駅設置の計画を発表。", "source": "S1"}
        self.assertFalse(text_ai.before_opening(plan, "高輪ゲートウェイ駅", 2020))
        self.assertTrue(text_ai.before_opening(plan | {"source": "S2"}, "高輪ゲートウェイ駅", 2020))
        line = {"year": 1900, "quote": "1900年：本線が開通。", "source": "S1"}
        self.assertTrue(text_ai.before_opening(line, "西駅", 1920))

    def test_an_about_without_the_station_as_subject_gets_it(self) -> None:
        checker = text_ai.Checker([{"id": "S1", "title": "丹荘駅", "text": ""}], "丹荘")
        self.assertEqual(
            checker.with_subject("埼玉県神川町にあるJR東日本八高線の駅である。"),
            "丹荘駅は、埼玉県神川町にあるJR東日本八高線の駅である。",
        )
        kept = "丹荘駅は八高線の駅である。"
        self.assertEqual(checker.with_subject(kept), kept)
        self.assertEqual(checker.with_subject("町の駅。"), "町の駅。")

    def test_katakana_is_translated_and_hiragana_line_nicknames_get_a_reading(self) -> None:
        names = text_names.table(["快速「エアポート」が停車する。紀勢本線（きのくに線）の駅である。"], [], {})
        self.assertNotIn("エアポート", names)
        self.assertEqual(names["きのくに線"]["kana"], "きのくに線")
        self.assertTrue(text_names.same_reading("Kinokuni Line", "きのくにせん"))

    def test_city_names_lose_their_romanized_suffix(self) -> None:
        self.assertEqual(text_names.place_en("Kaiyō-chō"), "Kaiyō")
        self.assertEqual(text_names.place_en("Shūnan-shi"), "Shūnan")
        self.assertEqual(text_names.place_en("Kita-ku, Osaka"), "Kita Ward, Osaka")
        self.assertEqual(text_names.place_en("Tanabe"), "Tanabe")
        station = {"prefecture_ja": "徳島県", "prefecture_en": "Tokushima Prefecture", "city_ja": "海陽町"}
        self.assertEqual(text_names.station_labels(station | {"city_en": "Kaiyō-chō"})["海陽町"], "Kaiyō")

    def test_only_the_word_before_town_or_city_must_be_a_known_name(self) -> None:
        known = text_ai.known_words({"伊達市": {"ja": "伊達市", "en": "Date", "kana": None}}, {})
        dropped: list[dict] = []
        text = "Becomes Date Town as the town system takes effect."
        self.assertEqual(text_ai.checked_text(text, set(), dropped, "timeline", known), text)
        self.assertIsNone(text_ai.checked_text("Joins Usu Town.", set(), dropped, "timeline", known))

    def test_modern_era_names_are_allowed_and_possessives_do_not_count(self) -> None:
        merger = text_ai.Merger({"romanized": []}, {}, [])
        text = "An imperial train for Emperor Shōwa's visit arrives."
        self.assertEqual(merger.text(text, "timeline"), text)
        self.assertIsNone(merger.text("In the Kaō era, a manor is set up.", "highlights"))

    def test_parcels_are_not_freight(self) -> None:
        merger = text_ai.Merger({"romanized": []}, {}, [])
        self.assertIsNone(merger.text("Freight handling ends.", "timeline", "荷物の扱いを廃止する"))
        self.assertEqual(
            merger.text("Parcel handling ends.", "timeline", "荷物の扱いを廃止する"), "Parcel handling ends."
        )
        self.assertEqual(
            merger.text("Freight and parcel handling ends.", "timeline", "貨物・荷物の扱いを廃止する"),
            "Freight and parcel handling ends.",
        )
        self.assertEqual(merger.dropped[0]["reason"], "term translated with the wrong meaning")

    def test_a_rejected_romanization_does_not_drop_a_name_the_table_knows(self) -> None:
        names = {
            "海陽町": {"ja": "海陽町", "en": "Kaiyō", "kana": None},
            "海陽": {"ja": "海陽", "en": None, "kana": None},
        }
        merger = text_ai.Merger({"romanized": [{"ja": "海陽", "en": "Kaiyō"}]}, names, [])
        self.assertEqual(merger.rejected, [])
        self.assertEqual(
            merger.text("Three towns merge into Kaiyō Town.", "timeline"), "Three towns merge into Kaiyō Town."
        )
        other = text_ai.Merger({"romanized": [{"ja": "宍喰", "en": "Shishikui"}]}, names, [])
        self.assertEqual(other.rejected, ["Shishikui"])


class RunSixRulesTests(unittest.TestCase):
    def test_town_formation_includes_setting_up_and_skips_parts_districts_and_councils(self) -> None:
        def ok(quote: str) -> bool:
            return text_ai.town_event_ok({"source": "S2", "quote": quote})

        self.assertTrue(ok("河北郡高松町、七塚町及び宇ノ気町を廃し、その区域をもってかほく市を設置する。"))
        self.assertTrue(ok("函館支庁管内の福山町・上磯町・八雲町についで4番目の町政が施行され森町となる。"))
        self.assertFalse(ok("1950年 - 岡部村の一部が深谷市に編入。"))
        self.assertFalse(ok("1896年 - 揖宿郡が頴娃郡を編入し、揖宿郡頴娃村となる。"))
        self.assertFalse(ok("1896年 - 西群馬郡と片岡郡が合併し、群馬郡が発足。"))
        self.assertFalse(ok("2012年 - 一関市、平泉町の境界変更（一関市に編入する区域：字塩沢の一部）。"))
        self.assertTrue(ok("2011年 - 東磐井郡藤沢町を編入合併。これにより、東磐井郡が消滅。"))
        self.assertTrue(ok("1954年 - 不破郡関ケ原町・玉村・今須村及び岩手村の一部が合併し、関ケ原町となる。"))
        self.assertFalse(ok("2003年 - 新得町・鹿追町任意合併協議会が設立され、翌年解散。"))

    def test_town_timeline_keeps_the_formation_events_first_within_its_limit(self) -> None:
        sources = [{"id": "S2", "title": "東市", "text": ""}]
        names = "北南中上下山川谷田"
        lines = [f"{1900 + index}年：{name}村を編入。" for index, name in enumerate(names)]
        lines.append("1950年：東町が市制を施行し東市となる。")
        sources[0]["text"] = "\n".join(lines)
        events = [{"year": int(line[:4]), "text": line[6:], "quote": line, "source": "S2"} for line in lines]
        kept, dropped = text_ai.validate({"timeline": events}, sources, timeline_max=text_ai.TOWN_TIMELINE_MAX)
        self.assertEqual(len(kept["timeline"]), text_ai.TOWN_TIMELINE_MAX)
        self.assertIn(1950, [event["year"] for event in kept["timeline"]])
        self.assertEqual([item["reason"] for item in dropped], ["over the limit"] * 2)

    def test_highlights_about_violent_crime_are_dropped(self) -> None:
        sources = [{"id": "S2", "title": "東市", "text": "1938年5月21日：西加茂村で津山30人殺し事件が起きる。"}]
        item = {"text": "1938年に津山30人殺し事件が起きた。", "quotes": [sources[0]["text"]], "source": "S2"}
        self.assertEqual(text_ai.Checker(sources, "").highlight(item), "violent crime")

    def test_designation_words_are_not_place_names(self) -> None:
        known = text_ai.known_words({"新居浜市": {"ja": "新居浜市", "en": "Niihama", "kana": None}}, {})
        text = "In 1964 the region including Niihama City was designated a New Industrial City."
        self.assertEqual(text_ai.checked_text(text, set(), [], "highlights", known), text)


class OperatorStationTests(unittest.TestCase):
    def test_an_operator_item_without_an_article_uses_the_station_it_is_part_of(self) -> None:
        sources = text_sources.collect("Q12", fx.fake_request)
        self.assertEqual([(source["id"], source["title"]) for source in sources], [("S1", "西駅"), ("S2", "西市")])
        self.assertEqual(text_sources.collect("Q13", fx.fake_request), [])

    def test_the_text_names_the_station_as_its_article_does(self) -> None:
        sources = [{"id": "S1", "title": "品川駅"}]
        station = {"name_ja": "JR東日本品川駅", "name_en": "JR East Shinagawa Station"}
        self.assertEqual(
            text_run.article_station(station, sources), {"name_ja": "品川駅", "name_en": "Shinagawa Station"}
        )
        moved = {"name_ja": "山科駅 (JR西日本)", "name_en": "Yamashina Station (JR West)"}
        self.assertEqual(
            text_run.article_station(moved, [{"id": "S1", "title": "山科駅"}])["name_en"], "Yamashina Station"
        )
        same = {"name_ja": "品川駅", "name_en": "Shinagawa Station"}
        self.assertIs(text_run.article_station(same, sources), same)
        self.assertIs(text_run.article_station(station, [{"id": "S1", "title": "目黒駅"}]), station)
        self.assertIs(text_run.article_station(station, []), station)

    def test_a_run_writes_text_for_an_operator_item(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            (root / "data").mkdir()
            operator = {"id": "Q12", "name_ja": "JR東日本西駅", "name_en": "JR East Nishi Station", "status": "open"}
            stations = [*fx.STATIONS, operator | {"parent_id": None, "lat": 34.0}]
            (root / "data" / "stations.json").write_text(json.dumps(stations), encoding="utf-8")
            replies = root / "replies"
            fx.write_replies(replies, qid="Q12")
            argv = ["--data", str(root / "data"), "--out", str(root / "out"), "--report", str(root / "r.md")]
            argv += ["--stations", "Q12", "--mode", "replay", "--replies", str(replies)]
            text_run.run(text_run.parse(argv), fx.fake_request)
            record = json.loads((root / "out" / "stations" / "Q12.json").read_text(encoding="utf-8"))
        self.assertEqual((record["name_ja"], record["status"], record["town"]), ("JR東日本西駅", "ai", "Q93"))
        self.assertEqual(record["about"]["ja"], "西駅は架空県西市にある架空旅客鉄道の駅である。")


class TownCorrectionAndWeakTests(unittest.TestCase):
    def setUp(self) -> None:
        self.folder = tempfile.TemporaryDirectory()
        self.root = Path(self.folder.name)

    def tearDown(self) -> None:
        self.folder.cleanup()

    def test_a_term_must_appear_in_its_quote(self) -> None:
        sources = text_sources.collect("Q7", fx.fake_request)[:1]
        term = {
            "term": "高架",
            "text": "駅である。",
            "quotes": ["西駅（にしえき）は、架空県西市にある架空旅客鉄道の駅である。"],
            "source": "S1",
        }
        self.assertEqual(text_ai.Checker(sources, "西").term(term), "term not in quote")

    def test_a_station_without_a_town_article_has_no_town(self) -> None:
        with mock.patch.object(text_run.text_sources, "collect", side_effect=lambda qid, request: []):
            job = text_run.prepare(fx.STATIONS[0], fx.fake_request)
        self.assertIsNone(job["town_id"])
        self.assertEqual(text_run.town_jobs([job]), [])
        self.assertEqual(text_run.town_id({"title": "西市"}), "西市")
        self.assertIsNone(text_run.town_name_en({"title": "高森町 (長野県)"}))
        self.assertEqual(
            text_run.town_name_en({"title": "高森町 (長野県)", "labels": {"高森町": "Takamori-machi"}}), "Takamori"
        )

    def test_corrections_change_or_drop_one_item_and_stay_applied(self) -> None:
        record = {
            "station_id": "Q7",
            "about": {"ja": "古い紹介。", "en": "Old.", "quotes": ["q"]},
            "timeline": [{"year": 1986, "ja": "荷物の扱いを廃止する。", "en": "Freight handling ends."}],
            "places": [{"ja": "城の跡である。", "en": "A castle ruin."}],
        }
        corrections = [
            {
                "id": "c1",
                "target": "Q7",
                "kind": "timeline",
                "match": "荷物の扱いを廃止する。",
                "ja": "荷物の扱いを廃止する。",
                "en": "Parcel handling ends.",
            },
            {"id": "c2", "target": "Q7", "kind": "places", "match": "城の跡である。", "drop": True},
            {"id": "c3", "target": "Q7", "kind": "about", "ja": "新しい紹介。", "en": "New."},
            {"id": "c4", "target": "Q7", "kind": "timeline", "match": "ない文。", "ja": "x"},
            {"id": "c5", "target": "Q7", "kind": "highlights", "match": "x", "ja": "x"},
            {"id": "c6", "target": "Q8", "kind": "about", "ja": "x"},
        ]
        changed, unmatched = text_fix.apply(record, corrections)
        self.assertTrue(changed)
        self.assertEqual(unmatched, ["c4", "c5"])
        self.assertEqual(record["timeline"][0]["en"], "Parcel handling ends.")
        self.assertEqual(record["places"], [])
        self.assertEqual(record["about"], {"ja": "新しい紹介。", "en": "New.", "quotes": ["q"]})
        self.assertEqual(record["corrected"], ["c1", "c2", "c3"])
        self.assertEqual(text_fix.apply(record, corrections), (False, ["c4", "c5"]))
        empty = {"town_id": "Q93", "about": None}
        text_fix.apply(empty, [{"id": "c7", "target": "Q93", "kind": "about", "ja": "町。"}])
        self.assertEqual(empty["about"], {"ja": "町。", "en": None, "quotes": []})
        text_fix.apply(empty, [{"id": "c8", "target": "Q93", "kind": "about", "drop": True}])
        self.assertIsNone(empty["about"])
        self.assertEqual(text_fix.load(self.root / "missing.json"), [])

    def test_an_english_text_written_by_hand_replaces_only_the_english(self) -> None:
        path = self.root / "english.json"
        entries = [
            {"target": "Q7", "kind": "timeline", "match": "駅が開業する。", "en": "Kunikane Station opens."},
            {
                "target": "Q7",
                "kind": "glossary",
                "match": "鉄道である。",
                "en": "A railway.",
                "term_en": "Banshū Railway",
            },
            {"target": "Q7", "kind": "title", "match": "歴史", "en": "History"},
            {"target": "Q93", "kind": "town_name", "match": "八軒", "en": "Hachiken"},
        ]
        path.write_text(json.dumps(entries, ensure_ascii=False), encoding="utf-8")
        english = text_fix.load_english(path)
        record = {
            "station_id": "Q7",
            "about": None,
            "timeline": [{"ja": "駅が開業する。", "en": "A station opens."}, {"ja": "別の文。", "en": "Other."}],
            "story": {
                "title": {"ja": "歴史", "en": None},
                "glossary": [{"ja": "鉄道である。", "en": "x", "term_en": ""}],
            },
        }
        self.assertTrue(text_fix.translate(record, english))
        self.assertEqual([event["en"] for event in record["timeline"]], ["Kunikane Station opens.", "Other."])
        self.assertEqual(record["story"]["title"]["en"], "History")
        self.assertEqual(record["story"]["glossary"][0]["term_en"], "Banshū Railway")
        self.assertFalse(text_fix.translate(record, english))
        town = {"town_id": "Q93", "name_ja": "八軒", "name_en": None}
        self.assertTrue(text_fix.translate(town, english))
        self.assertEqual(town["name_en"], "Hachiken")
        self.assertFalse(text_fix.translate({"place_id": "Q5", "history": []}, english))

    def test_a_run_applies_corrections_to_kept_text_without_a_model_call(self) -> None:
        data = self.root / "data"
        data.mkdir()
        (data / "stations.json").write_text(json.dumps(fx.STATIONS), encoding="utf-8")
        out = self.root / "out"
        replies = self.root / "replies"
        fx.write_replies(replies)
        base = ["--data", str(data), "--out", str(out), "--report", str(self.root / "r.md"), "--stations", "Q7"]
        text_run.run(text_run.parse([*base, "--mode", "replay", "--replies", str(replies)]), fx.fake_request)
        correction = {
            "id": "c1",
            "target": "Q93",
            "kind": "highlights",
            "match": "1960年に西港で大きな祭りが始まった。",
            "drop": True,
        }
        missing = {"id": "c2", "target": "Q7", "kind": "timeline", "match": "ない。", "ja": "x"}
        (out / "corrections.json").write_text(json.dumps([correction, missing], ensure_ascii=False), encoding="utf-8")
        text_run.run(text_run.parse(base), fx.fake_request)
        town = json.loads((out / "towns" / "Q93.json").read_text(encoding="utf-8"))
        self.assertEqual(len(town["highlights"]), 1)
        self.assertEqual(town["corrected"], ["c1"])
        self.assertIn("Corrections that matched nothing: c2.", (self.root / "r.md").read_text(encoding="utf-8"))

    def test_weak_report_ranks_records_by_their_problems(self) -> None:
        text = self.root / "text"
        records = {
            "stations/Q1.json": {"station_id": "Q1", "name_ja": "一駅", "status": "no-source", "review": []},
            "stations/Q2.json": {
                "station_id": "Q2",
                "name_ja": "二駅",
                "status": "ai",
                "review": ["closed"],
                "about": {"ja": "駅。", "en": None},
                "timeline": [{"ja": "開業。", "en": None}, {"ja": "改築。", "en": "Rebuilt."}],
                "dropped": [{}, {}],
            },
            "stations/Q3.json": {
                "station_id": "Q3",
                "name_ja": "三駅",
                "status": "ai",
                "about": {"ja": "駅。", "en": "A station."},
                "timeline": [{"ja": "開業。", "en": "Opens."}],
            },
            "towns/Q9.json": {"town_id": "Q9", "name_ja": "九町", "status": "ai", "about": None, "timeline": []},
        }
        for name, record in records.items():
            path = text / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(json.dumps(record, ensure_ascii=False), encoding="utf-8")
        found = text_weak.rows(text)
        self.assertEqual([row["id"] for row in found], ["Q1", "Q2", "Q9"])
        self.assertEqual(found[1]["issues"], {"review": 1, "english_missing": 2, "dropped": 2})
        report = text_weak.report(found, 2)
        self.assertIn("| 10 | station | 一駅 (Q1) | no_source 1 |", report)
        self.assertIn("Stations to re-run: Q1 Q2", report)
        with mock.patch("builtins.print") as printed:
            self.assertEqual(text_weak.main(["--text", str(text)]), 0)
        self.assertIn("九町", printed.call_args.args[0])

    def test_a_failing_station_is_reported_and_the_rest_still_run(self) -> None:
        data = self.root / "data"
        data.mkdir()
        (data / "stations.json").write_text(json.dumps(fx.STATIONS), encoding="utf-8")
        replies = self.root / "replies"
        replies.mkdir()
        argv = ["--data", str(data), "--out", str(self.root / "out"), "--report", str(self.root / "r.md")]
        args = text_run.parse([*argv, "--mode", "replay", "--replies", str(replies), "--workers", "4"])
        calls: list[str] = []

        def counted(url: str) -> dict:
            calls.append(url)
            return fx.fake_request(url)

        with mock.patch("sys.stderr", new_callable=io.StringIO) as progress:
            text_run.run(args, counted)
        self.assertIn("stations: 2/2", progress.getvalue())
        self.assertIn("towns: 1/1", progress.getvalue())
        report = (self.root / "r.md").read_text(encoding="utf-8")
        self.assertIn("- Q7: ModelError: no recorded reply", report)
        self.assertIn("- Q93: ModelError: no recorded reply", report)
        self.assertIn("| 西駅 (Q7) |", report)
        self.assertIn("| error |", report)
        self.assertEqual(len(calls), len(set(calls)))
        fetch = text_run.cached(counted)
        before = len(calls)
        self.assertEqual(fetch(calls[0]), fetch(calls[0]))
        self.assertEqual(len(calls), before + 1)
        no_source = json.loads((self.root / "out" / "stations" / "Q8.json").read_text(encoding="utf-8"))
        self.assertEqual(no_source["status"], "no-source")

    def test_live_model_can_save_its_replies(self) -> None:
        model = text_model.LiveModel(FakeClient(fake_response()), save=self.root / "saved")
        self.assertEqual(model.complete("Q7-ja", {}), {"ok": True})
        self.assertEqual(json.loads((self.root / "saved" / "Q7-ja.json").read_text()), {"ok": True})


class FakeClient:
    def __init__(self, response) -> None:
        self.calls: list[dict] = []
        self.messages = types.SimpleNamespace(create=self.create)
        self.response = response

    def create(self, **request):
        self.calls.append(request)
        return self.response


class ModelTests(unittest.TestCase):
    def test_live_model_reads_the_text_block_and_counts_usage(self) -> None:
        client = FakeClient(fake_response())
        model = text_model.LiveModel(client)
        self.assertEqual(model.complete("Q7-ja", {"model": "m"}), {"ok": True})
        self.assertEqual(client.calls, [{"model": "m"}])
        self.assertEqual(model.usage, {"input_tokens": 10, "output_tokens": 5})

    def test_live_model_rejects_refusals_cut_replies_and_missing_text(self) -> None:
        for response, message in (
            (fake_response("refusal"), "declined"),
            (fake_response("max_tokens"), "max_tokens"),
            (fake_response(blocks=[]), "no text"),
        ):
            with self.assertRaisesRegex(text_model.ModelError, message):
                text_model.LiveModel(FakeClient(response)).complete("x", {})

    def test_live_model_needs_a_key(self) -> None:
        with mock.patch.dict(os.environ, {}, clear=True), self.assertRaisesRegex(text_model.ModelError, "not set"):
            text_model.LiveModel()

    def test_live_model_builds_the_sdk_client_when_a_key_is_set(self) -> None:
        fake_sdk = types.SimpleNamespace(Anthropic=lambda max_retries: f"client {max_retries}")
        with (
            mock.patch.dict(os.environ, {"ANTHROPIC_API_KEY": "test"}),
            mock.patch.dict("sys.modules", {"anthropic": fake_sdk}),
        ):
            self.assertEqual(text_model.LiveModel().client, "client 6")

    def test_estimate_and_cost(self) -> None:
        request = text_ai.rewrite_request("西駅", [], [])
        estimate = text_model.estimate(request, 100)
        self.assertEqual(
            estimate["output_tokens"], text_model.REWRITE_OUTPUT_TOKENS + text_model.TRANSLATE_OUTPUT_TOKENS
        )
        self.assertGreater(estimate["input_tokens"], 100)
        self.assertAlmostEqual(text_model.cost(1_000_000, 1_000_000), 0.60)

    def test_replay_model_needs_a_recorded_reply(self) -> None:
        with (
            tempfile.TemporaryDirectory() as folder,
            self.assertRaisesRegex(text_model.ModelError, "no recorded reply"),
        ):
            text_model.ReplayModel(Path(folder)).complete("Q7-ja", {})


class RunTests(unittest.TestCase):
    def setUp(self) -> None:
        self.folder = tempfile.TemporaryDirectory()
        self.root = Path(self.folder.name)
        (self.root / "data").mkdir()
        (self.root / "data" / "stations.json").write_text(json.dumps(fx.STATIONS), encoding="utf-8")
        (self.root / "data" / "lines.json").write_text(json.dumps(fx.LINES), encoding="utf-8")

    def tearDown(self) -> None:
        self.folder.cleanup()

    def args(self, *extra: str):
        return text_run.parse(
            [
                "--data",
                str(self.root / "data"),
                "--out",
                str(self.root / "out"),
                "--report",
                str(self.root / "build" / "report.md"),
                "--today",
                "2026-12-20",
                *extra,
            ]
        )

    def record(self, qid: str = "Q7") -> dict:
        return json.loads((self.root / "out" / "stations" / f"{qid}.json").read_text(encoding="utf-8"))

    def test_dry_run_writes_rule_timeline_prompt_and_estimate(self) -> None:
        prompts = self.root / "prompts"
        text_run.run(self.args("--stations", "Q7", "Q8", "--prompts", str(prompts)), fx.fake_request)
        record = self.record()
        self.assertEqual(record["status"], "dry-run")
        years = [event["year"] for event in record["rule_timeline"]]
        self.assertEqual(years, [1888, 1906, 1950, 1972, 2019, 2020])
        self.assertEqual(record["town"], "Q93")
        town = json.loads((self.root / "out" / "towns" / "Q93.json").read_text(encoding="utf-8"))
        self.assertEqual((town["status"], town["name_en"]), ("dry-run", "Nishi"))
        self.assertEqual([event["year"] for event in town["rule_timeline"]], [1889, 1919])
        self.assertIn("市区町村: 西市", (prompts / "town-Q93.txt").read_text(encoding="utf-8"))
        self.assertEqual(record["sources"][0]["chars"], len(text_sources.collect("Q7", fx.fake_request)[0]["text"]))
        self.assertNotIn("text", record["sources"][0])
        self.assertEqual(record["notice"], text_run.NOTICE)
        self.assertIn('<source id="S1"', (prompts / "Q7.txt").read_text(encoding="utf-8"))
        report = (self.root / "build" / "report.md").read_text(encoding="utf-8")
        self.assertIn("| 西駅 (Q7) | S1 西駅 (rev 101", report)
        self.assertIn("| 1 | ", report)
        self.assertIn("over all 2 shown stations in 2 municipalities", report)
        self.assertIn("| 西市 (Q93) | rev 202", report)
        self.assertEqual(self.record("Q8")["status"], "dry-run")

    def test_replay_writes_checked_japanese_and_english_text(self) -> None:
        replies = self.root / "replies"
        fx.write_replies(replies)
        text_run.run(self.args("--stations", "Q7", "--mode", "replay", "--replies", str(replies)), fx.fake_request)
        record = self.record()
        self.assertEqual(record["status"], "ai")
        self.assertEqual(record["model"], "claude-haiku-5-5")
        self.assertEqual([event["year"] for event in record["timeline"]], [1888, 1906, 1972])
        self.assertEqual(
            record["timeline"][1]["en"], "The station is nationalized under the Railway Nationalization Act."
        )
        self.assertEqual(len(record["dropped"]), 13)
        self.assertNotIn("highlights", record)
        self.assertEqual(record["places"][0]["name_en"], "Nishi Jōato")
        self.assertNotIn("readings", record["sources"][0])
        self.assertNotIn("continued", record["rule_timeline"][3])
        town = json.loads((self.root / "out" / "towns" / "Q93.json").read_text(encoding="utf-8"))
        self.assertEqual([item["en"][:5] for item in town["highlights"]], ["The t", "A big"])
        self.assertEqual([(event["year"], event["en"]) for event in town["timeline"]], [(1919, None)])
        self.assertEqual(
            [item["reason"] for item in town["dropped"]][:2],
            ["town event that is not about the town's formation", "routine local news"],
        )
        settings = {"today": "x", "labels": {}, "corrections": [], "unmatched": []}
        path = self.root / "out" / "stations" / "Q7.json"
        job = text_run.prepare(fx.STATIONS[0], fx.fake_request)
        self.assertEqual(text_run.process(job, object(), path, text_run.STATION_KIND, settings), "unchanged")
        with mock.patch.object(text_ai, "PROMPT_VERSION", text_ai.PROMPT_VERSION + 1):
            self.assertFalse(text_run.unchanged(record, job))
        self.assertEqual(text_run.process(job, None, path, text_run.STATION_KIND, settings), "kept")

    def test_a_translation_that_does_not_match_keeps_the_japanese_without_english(self) -> None:
        replies = self.root / "replies"
        fx.write_replies(replies, translate=fx.TRANSLATE_REPLY | {"glossary": []})
        text_run.run(self.args("--stations", "Q7", "--mode", "replay", "--replies", str(replies)), fx.fake_request)
        record = self.record()
        self.assertEqual(record["status"], "ai")
        self.assertEqual([event["year"] for event in record["timeline"]], [1888, 1906, 1972])
        self.assertEqual({event["en"] for event in record["timeline"]}, {None})
        self.assertIsNone(record["about"]["en"])
        self.assertEqual((record["glossary"][0]["term_en"], record["glossary"][0]["en"]), (None, None))
        self.assertEqual((record["places"][0]["name_en"], record["places"][0]["en"]), (None, None))
        self.assertEqual(record["dropped"][-1]["reason"], "English left out: glossary count differs")
        job = text_run.prepare(fx.STATIONS[0], fx.fake_request)
        self.assertFalse(text_run.unchanged(record, job))

    def test_station_without_source_is_marked(self) -> None:
        replies = self.root / "replies"
        text_run.run(self.args("--stations", "Q8", "--mode", "replay", "--replies", str(replies)), fx.fake_request)
        self.assertEqual(self.record("Q8")["status"], "no-source")

    def test_live_mode_stops_above_the_budget_before_any_call(self) -> None:
        with self.assertRaisesRegex(SystemExit, "above --max-usd"):
            text_run.run(self.args("--mode", "live", "--max-usd", "0"), fx.fake_request)

    def test_live_mode_reports_measured_usage(self) -> None:
        replies = self.root / "replies"
        fx.write_replies(replies)
        replay = text_model.ReplayModel(replies)
        replay.usage = {"input_tokens": 7, "output_tokens": 3}
        with mock.patch.object(text_run, "make_model", return_value=replay):
            text_run.run(self.args("--stations", "Q7", "--mode", "live"), fx.fake_request)
        self.assertIn("Measured usage: 7 input, 3 output tokens.", (self.root / "build" / "report.md").read_text())

    def test_unknown_station_and_missing_replies_fail(self) -> None:
        with self.assertRaisesRegex(SystemExit, "not a shown station: Q9"):
            text_run.run(self.args("--stations", "Q9"), fx.fake_request)
        with self.assertRaisesRegex(SystemExit, "--replies is required"):
            text_run.make_model("replay", None)
        with mock.patch.dict(os.environ, {}, clear=True), self.assertRaises(text_model.ModelError):
            text_run.make_model("live", None)

    def test_main_runs_without_report(self) -> None:
        with mock.patch.object(text_run.text_sources, "collect", side_effect=lambda qid, request: []):
            argv = ["--data", str(self.root / "data"), "--out", str(self.root / "out"), "--stations", "Q8"]
            with mock.patch("builtins.print"):
                self.assertEqual(text_run.main(argv), 0)
        self.assertEqual(self.record("Q8")["status"], "dry-run")


if __name__ == "__main__":
    unittest.main()

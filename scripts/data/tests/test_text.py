import json
import os
import tempfile
import types
import unittest
from pathlib import Path
from unittest import mock

import text_ai
import text_dates
import text_model
import text_run
import text_sections
import text_sources

from tests import text_fixtures as fx


class DatesTests(unittest.TestCase):
    def test_era_years(self) -> None:
        self.assertEqual(text_dates.era_year("明治", "21"), 1888)
        self.assertEqual(text_dates.era_year("令和", "元"), 2019)
        self.assertEqual(text_dates.years_in("1888年（明治21年）と昭和47年"), {1888, 1972})

    def test_chronology_reads_both_orders_month_lines_and_checks_the_era(self) -> None:
        events = text_dates.chronology(fx.STATION_ARTICLE)
        self.assertEqual([event["year"] for event in events], [1888, 1906, 1950, 2019, 1972, 1888])
        self.assertEqual(events[1]["era"], "明治39年")
        self.assertEqual(events[1]["quote"], "12月1日：鉄道国有法により国有化。")
        self.assertFalse(events[2]["era_ok"])
        self.assertTrue(events[3]["era_ok"])
        self.assertEqual(events[3]["text"], "新しい駅ビルが完成。")

    def test_lines_without_a_dated_entry_are_skipped(self) -> None:
        self.assertEqual(text_dates.chronology("3月1日：年がないので使わない。\n2000年代に発展した。\n1900年"), [])
        self.assertEqual(text_dates.chronology("1900年\n\n5月：月だけの項目。")[0]["month"], 5)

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
        self.assertIn("日本語", request["system"])

    def test_validate_keeps_only_items_backed_by_the_source(self) -> None:
        kept, dropped = text_ai.validate(fx.REWRITE_REPLY, self.sources)
        self.assertEqual([event["year"] for event in kept["timeline"]], [1888, 1906, 1919, 1972])
        self.assertEqual([place["name"] for place in kept["places"]], ["西城跡"])
        self.assertEqual([term["term"] for term in kept["glossary"]], ["鉄道国有法"])
        reasons = sorted((item["kind"], item["reason"]) for item in dropped)
        self.assertEqual(
            reasons,
            [
                ("glossary", "term not in quote"),
                ("places", "name not in quote"),
                ("timeline", "quote not in source"),
                ("timeline", "unknown source"),
                ("timeline", "year not in quote"),
            ],
        )

    def test_validate_drops_bad_about_long_text_and_extra_items(self) -> None:
        quote = fx.REWRITE_REPLY["timeline"][0]
        reply = {
            "about": {"text": "", "quotes": []},
            "timeline": [quote | {"text": "あ" * 200}, *[quote] * 14],
            "places": [],
            "glossary": [],
        }
        kept, dropped = text_ai.validate(reply, self.sources)
        self.assertIsNone(kept["about"])
        self.assertEqual(len(kept["timeline"]), text_ai.TIMELINE_MAX)
        reasons = [item["reason"] for item in dropped]
        self.assertEqual(reasons.count("over the limit"), 2)
        self.assertIn("text empty or too long", reasons)
        by_id = {"S1": "西城跡は城の跡。"}
        self.assertEqual(
            text_ai.place_problem({"name": "西城跡", "quote": "西城跡は城", "source": "S2"}, by_id), "unknown source"
        )
        self.assertEqual(
            text_ai.term_problem({"term": "城", "quote": "ない文章です", "source": "S1"}, by_id), "quote not in source"
        )
        unbacked = {"text": "紹介文。", "quotes": ["資料にない文です。"]}
        self.assertEqual(text_ai.about_problem(unbacked, {"S1": "別の文。"}), "quote not in source")

    def test_translation_is_checked_and_merged(self) -> None:
        kept, _ = text_ai.validate(fx.REWRITE_REPLY, self.sources)
        request = text_ai.translate_request(kept)
        payload = json.loads(request["messages"][0]["content"])
        self.assertEqual(payload["timeline"][0], "架空鉄道の駅として開業。")
        self.assertIsNone(text_ai.translation_problem(kept, fx.TRANSLATE_REPLY))
        merged = text_ai.merge(kept, fx.TRANSLATE_REPLY)
        self.assertEqual(merged["timeline"][0]["en"], "The Kakū Railway station opens.")
        self.assertEqual(merged["places"][0]["name_en"], "Nishi Castle ruins")
        self.assertEqual(merged["glossary"][0]["reading"], "てつどうこくゆうほう")
        self.assertEqual(merged["about"]["ja"], kept["about"]["text"])

    def test_translation_problems(self) -> None:
        kept, _ = text_ai.validate(fx.REWRITE_REPLY, self.sources)
        short = fx.TRANSLATE_REPLY | {"places": []}
        self.assertEqual(text_ai.translation_problem(kept, short), "places count differs")
        self.assertEqual(text_ai.translation_problem(kept, fx.TRANSLATE_REPLY | {"about": ""}), "about missing")
        dated = kept | {"timeline": [kept["timeline"][0] | {"text": "1888年に開業。"}]}
        lost = fx.TRANSLATE_REPLY | {"timeline": ["The station opens."]}
        self.assertEqual(text_ai.translation_problem(dated, lost), "year changed in translation")
        nothing = {"about": None, "timeline": [], "places": [], "glossary": []}
        self.assertEqual(json.loads(text_ai.translate_request(nothing)["messages"][0]["content"])["about"], "")
        self.assertIsNone(text_ai.merge(nothing, {"about": "", "timeline": [], "places": [], "glossary": []})["about"])


def fake_response(stop_reason: str = "end_turn", blocks: list | None = None):
    text = types.SimpleNamespace(type="text", text='{"ok": true}')
    thinking = types.SimpleNamespace(type="thinking", thinking="")
    usage = types.SimpleNamespace(input_tokens=10, output_tokens=5)
    content = [thinking, text] if blocks is None else blocks
    return types.SimpleNamespace(stop_reason=stop_reason, content=content, usage=usage)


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
        fake_sdk = types.SimpleNamespace(Anthropic=lambda: "client")
        with (
            mock.patch.dict(os.environ, {"ANTHROPIC_API_KEY": "test"}),
            mock.patch.dict("sys.modules", {"anthropic": fake_sdk}),
        ):
            self.assertEqual(text_model.LiveModel().client, "client")

    def test_estimate_and_cost(self) -> None:
        request = text_ai.rewrite_request("西駅", [], [])
        estimate = text_model.estimate(request, 100)
        self.assertEqual(estimate["output_tokens"], 4500)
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
        self.assertEqual(years, [1888, 1889, 1906, 1919, 1950, 1972, 2019])
        self.assertEqual(record["sources"][0]["chars"], len(text_sources.collect("Q7", fx.fake_request)[0]["text"]))
        self.assertNotIn("text", record["sources"][0])
        self.assertEqual(record["notice"], text_run.NOTICE)
        self.assertIn('<source id="S1"', (prompts / "Q7.txt").read_text(encoding="utf-8"))
        report = (self.root / "build" / "report.md").read_text(encoding="utf-8")
        self.assertIn("| 西駅 (Q7) | S1 西駅 (rev 101", report)
        self.assertIn("| 1 | ", report)
        self.assertIn("over all 2 shown stations", report)
        self.assertEqual(self.record("Q8")["status"], "dry-run")

    def test_replay_writes_checked_japanese_and_english_text(self) -> None:
        replies = self.root / "replies"
        fx.write_replies(replies)
        text_run.run(self.args("--stations", "Q7", "--mode", "replay", "--replies", str(replies)), fx.fake_request)
        record = self.record()
        self.assertEqual(record["status"], "ai")
        self.assertEqual(record["model"], "claude-haiku-5-5")
        self.assertEqual([event["year"] for event in record["timeline"]], [1888, 1906, 1919, 1972])
        self.assertEqual(record["timeline"][1]["en"], "The station is nationalized.")
        self.assertEqual(len(record["dropped"]), 5)
        status = text_run.process(text_run.prepare(fx.STATIONS[0], fx.fake_request), object(), self.root / "out", "x")
        self.assertEqual(status, "unchanged")
        dry = text_run.process(text_run.prepare(fx.STATIONS[0], fx.fake_request), None, self.root / "out", "x")
        self.assertEqual(dry, "kept")

    def test_replay_rejects_a_translation_that_does_not_match(self) -> None:
        replies = self.root / "replies"
        fx.write_replies(replies, translate=fx.TRANSLATE_REPLY | {"glossary": []})
        text_run.run(self.args("--stations", "Q7", "--mode", "replay", "--replies", str(replies)), fx.fake_request)
        record = self.record()
        self.assertEqual(record["status"], "rejected")
        self.assertEqual(record["timeline"], [])
        self.assertEqual(record["dropped"][-1]["reason"], "glossary count differs")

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

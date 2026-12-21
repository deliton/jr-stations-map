import http.client
import io
import unittest
import urllib.error

import commons
import missing
import web
import wikidata
import wikidata_lines

from tests import fixtures


class WikidataTests(unittest.TestCase):
    def test_fetch_resolves_operators_and_merges_shared_stations(self) -> None:
        operators, stations = wikidata.fetch(request=fixtures.fake_request)
        self.assertEqual([o["id"] for o in operators], [o.id for o in wikidata.OPERATORS])
        self.assertEqual(operators[3]["qid"], fixtures.OPERATOR_QIDS["jr-west"])
        self.assertEqual([s["id"] for s in stations], ["Q7", "Q8", "Q42", "Q801551"])
        kyoto = stations[3]
        self.assertEqual(kyoto["operators"], ["jr-central", "jr-west"])
        self.assertEqual((kyoto["lat"], kyoto["lon"]), (34.985458, 135.758767))
        self.assertEqual(kyoto["opened_on"], "1877-02-06")
        self.assertEqual(kyoto["photo"], "Kyoto Station.jpg")
        self.assertEqual(kyoto["status"], "open")
        self.assertEqual(stations[2]["status"], "closed")
        self.assertEqual(stations[2]["parent_id"], "Q801551")
        self.assertIsNone(kyoto["parent_id"])
        self.assertEqual(kyoto["use_state"], "Q55654238")

    def test_company_items_of_one_station_come_under_the_station_item_they_are_part_of(self) -> None:
        _, stations = wikidata.fetch(request=fixtures.shinagawa_request)
        by_id = {s["id"]: s for s in stations}
        shinagawa = by_id["Q30"]
        self.assertEqual(shinagawa["name_ja"], "品川駅")
        self.assertEqual(shinagawa["name_en"], "Shinagawa Station")
        self.assertEqual(shinagawa["name_kana"], "しながわえき")
        self.assertEqual(shinagawa["operators"], ["jr-central", "jr-east"])
        self.assertEqual(shinagawa["opened_on"], "1872-06-12")
        self.assertEqual(shinagawa["photo"], "Shinagawa Shinkansen.jpg")
        self.assertIsNone(shinagawa["parent_id"])
        self.assertEqual(by_id["Q20"]["parent_id"], "Q30")
        self.assertEqual(by_id["Q21"]["parent_id"], "Q30")
        self.assertNotIn("Q31", by_id)
        self.assertNotIn("Q32", by_id)
        self.assertIsNone(by_id["Q22"]["parent_id"])
        shown = [
            s["id"]
            for s in stations
            if s["status"] == "open" and s["parent_id"] is None and "jr-east" in s["operators"]
        ]
        self.assertEqual(shown, ["Q30"])

    def test_parent_query_asks_for_railway_stations_by_id_in_batches(self) -> None:
        asked: list[str] = []

        def record(url: str, data: dict | None = None) -> dict:
            asked.append((data or {})["query"])
            return {"results": {"bindings": []}}

        original = wikidata.PARENT_BATCH
        wikidata.PARENT_BATCH = 2
        try:
            wikidata.fetch_parents({"Q1": {"part_of": ["Q9", "Q10", "Q11"]}, "Q9": {"part_of": []}}, record)
        finally:
            wikidata.PARENT_BATCH = original
        self.assertEqual(len(asked), 1)
        self.assertIn("VALUES ?s { wd:Q10 wd:Q11 }", asked[0])
        self.assertIn("wd:Q55488", asked[0])

    def test_ambiguous_operator_label_fails(self) -> None:
        bindings = fixtures.operator_bindings()
        bindings.append({"op": {"value": wikidata.ENTITY_PREFIX + "Q999"}, "label": {"value": "東日本旅客鉄道"}})
        with self.assertRaisesRegex(ValueError, "jr-east"):
            wikidata.resolve_operators(bindings, wikidata.OPERATORS)

    def test_missing_operator_fails(self) -> None:
        with self.assertRaisesRegex(ValueError, "jr-hokkaido"):
            wikidata.resolve_operators([], wikidata.OPERATORS)

    def test_parsers_reject_unusable_values(self) -> None:
        self.assertEqual(wikidata.parse_point(None), (None, None))
        self.assertEqual(wikidata.parse_point("Polygon(1 2)"), (None, None))
        self.assertIsNone(wikidata.parse_date("-0500-01-01T00:00:00Z"))
        self.assertIsNone(wikidata.parse_date(None))
        self.assertIsNone(wikidata.photo_file("http://example.org/file.jpg"))
        self.assertIsNone(wikidata.value({"x": {"value": ""}}, "x"))
        self.assertEqual(wikidata.sort_key("L12"), (0, "L12"))

    def test_state_of_use_sets_the_status(self) -> None:
        self.assertEqual(wikidata.status(None, "Q811683"), "planned")
        self.assertEqual(wikidata.status(None, "Q111802839"), "suspended")
        self.assertEqual(wikidata.status(None, "Q11639308"), "closed")
        self.assertEqual(wikidata.status("2020-01-01", "Q55654238"), "closed")
        self.assertEqual(wikidata.status(None, None), "open")

    def test_station_query_names_operator_and_station_class(self) -> None:
        query = wikidata.stations_query("Q1234")
        self.assertIn("ps:P137 wd:Q1234 .", query)
        self.assertIn("wd:Q55488", query)
        self.assertIn("GROUP BY ?s", query)


def station(sid: str, name: str, lat: float, lon: float, operators: list[str]) -> dict:
    return {"id": sid, "name_ja": name, "lat": lat, "lon": lon, "operators": operators, "status": "open"}


class MissingStationTests(unittest.TestCase):
    def test_n02_stations_split_into_known_joined_moved_and_absent(self) -> None:
        stations = [
            station("Q1", "米原駅", 35.3147, 136.2906, ["jr-central"]),
            station("Q2", "JR西日本京都駅", 34.9854, 135.7587, ["jr-west"]),
            station("Q3", "遠い駅", None, None, ["jr-west"]),
            station("Q4", "坂田駅", 35.3783, 136.265, ["jr-west"]),
            station("Q5", "大久保駅", 34.68, 134.94, ["jr-west"]),
            station("Q6", "大久保駅", 35.0, 135.5, ["jr-west"]),
            {**station("Q7", "旧駅", 35.1, 135.1, ["jr-west"]), "status": "closed"},
            station("Q8", "広駅", 34.5, 133.5, ["jr-west"]),
        ]
        features = [
            {"operator": "jr-west", "name": "米原", "point": (35.3148, 136.2907)},
            {"operator": "jr-central", "name": "米原", "point": (35.3148, 136.2907)},
            {"operator": "jr-west", "name": "京都", "point": (34.9855, 135.7588)},
            {"operator": "jr-west", "name": "遠い", "point": (35.0, 135.0)},
            {"operator": "jr-west", "name": "坂田", "point": (35.3504, 136.2822)},
            {"operator": "jr-west", "name": "坂田", "point": (35.3506, 136.2824)},
            {"operator": "jr-west", "name": "大久保", "point": (34.9, 135.2)},
            {"operator": "jr-west", "name": "旧", "point": (35.5, 135.5)},
            {"operator": "jr-west", "name": "広", "point": (34.5001, 133.5001)},
            {"operator": "jr-west", "name": "広", "point": (34.6, 133.6)},
            {"operator": "jr-west", "name": "彦根", "point": (35.2716, 136.2614)},
            {"operator": "jr-west", "name": "彦根", "point": (35.2717, 136.2615)},
        ]
        joined, moved, absent = missing.split(features, stations)
        self.assertEqual(dict(joined), {"Q1": {"jr-west"}})
        self.assertEqual(moved, {"Q3": (35.0, 135.0), "Q4": (35.3505, 136.2823)})
        self.assertEqual(
            [(f["name"], f["operator"]) for f in absent],
            [("大久保", "jr-west"), ("広", "jr-west"), ("彦根", "jr-west"), ("旧", "jr-west")],
        )

    def test_a_moved_station_takes_the_n02_position_and_says_so(self) -> None:
        sakata = station("Q4", "坂田駅", 35.3783, 136.265, ["jr-west"])
        self.assertEqual(missing.placed(sakata, {}), {**sakata, "position": "wikidata"})
        moved = missing.placed(sakata, {"Q4": (35.3505, 136.2823)})
        self.assertEqual((moved["lat"], moved["lon"], moved["position"]), (35.3505, 136.2823, "mlit-n02"))
        self.assertIsNone(missing.placed(station("Q3", "遠い駅", None, None, []), {})["position"])

    def test_absent_stations_are_found_by_label_near_the_n02_point(self) -> None:
        asked: list[str] = []

        def record(url: str, data: dict | None = None) -> dict:
            asked.append((data or {})["query"])
            return fixtures.fake_request(url, data)

        absent = [{"operator": "jr-west", "name": "彦根", "point": (35.2716, 136.2614)}]
        absent.append({"operator": "jr-central", "name": "彦根", "point": (35.2716, 136.2614)})
        absent.append({"operator": "jr-west", "name": "無い", "point": (35.0, 135.0)})
        original = missing.BATCH
        missing.BATCH = 1
        try:
            found = missing.look_up(absent, {fixtures.OPERATOR_QIDS["jr-west"]}, record)
        finally:
            missing.BATCH = original
        self.assertEqual(len(asked), 2)
        self.assertIn('"彦根駅"@ja', asked[0])
        self.assertEqual(
            [(s["id"], s["name_en"], s["operators"]) for s in found],
            [("Q11", "Hikone Station", ["jr-central", "jr-west"])],
        )

    def test_a_station_run_only_by_another_company_is_not_taken(self) -> None:
        jr = {fixtures.OPERATOR_QIDS["jr-west"]}
        self.assertTrue(missing.run_by_others(fixtures.HIKONE_OHMI, jr))
        self.assertFalse(missing.run_by_others(fixtures.HIKONE, jr))
        shared = {
            **fixtures.HIKONE_OHMI,
            "runBy": {"value": fixtures.HIKONE_OHMI["runBy"]["value"] + "|" + wikidata.ENTITY_PREFIX + next(iter(jr))},
        }
        self.assertFalse(missing.run_by_others(shared, jr))

    def test_found_stations_join_the_list_and_known_ones_gain_the_company(self) -> None:
        stations = [
            {**station("Q7", "西駅", 34.99, 135.70, ["jr-west"]), "parent_id": None},
            {**station("Q99", "東駅", 35.5, 136.0, ["jr-west"]), "parent_id": None},
        ]
        result = missing.add(stations, fixtures.JR_STATIONS, {fixtures.OPERATOR_QIDS["jr-west"]}, fixtures.fake_request)
        self.assertEqual(
            [(s["id"], s["operators"]) for s in result],
            [("Q7", ["jr-central", "jr-west"]), ("Q11", ["jr-west"]), ("Q99", ["jr-west"])],
        )
        self.assertIsNone(result[1]["parent_id"])
        unchanged = missing.add(stations, [], set(), fixtures.fake_request)
        self.assertEqual(unchanged, [{**s, "position": "wikidata"} for s in stations])

    def test_label_query_asks_for_stations_and_their_operators(self) -> None:
        query = wikidata.labelled_query(["彦根駅", "京田辺駅"])
        self.assertIn('VALUES ?name { "彦根駅"@ja "京田辺駅"@ja }', query)
        self.assertIn("wd:Q55488", query)
        self.assertIn("?runBy", query)


class WikidataLinesBatchTests(unittest.TestCase):
    def test_stations_are_asked_for_in_batches(self) -> None:
        asked: list[str] = []

        def record(url: str, data: dict | None = None) -> dict:
            asked.append((data or {})["query"])
            return {"results": {"bindings": []}}

        original = wikidata_lines.STATION_BATCH
        wikidata_lines.STATION_BATCH = 2
        try:
            wikidata_lines.fetch({"jr-west": "Q103"}, {"Q1", "Q2", "Q10"}, record)
        finally:
            wikidata_lines.STATION_BATCH = original
        self.assertEqual(len(asked), 8)
        self.assertIn("VALUES ?s { wd:Q1 wd:Q2 }", asked[0])
        self.assertIn("VALUES ?s { wd:Q10 }", asked[4])

    def test_popular_line_items_are_asked_for_too(self) -> None:
        asked: list[str] = []

        def record(url: str, data: dict | None = None) -> dict:
            asked.append((data or {})["query"])
            return {"results": {"bindings": []}}

        wikidata_lines.fetch({"jr-east": "Q103"}, {"Q1"}, record, {"Q1191297"})
        self.assertIn("VALUES ?line { wd:Q1191297 }", asked[-1])


class CommonsTests(unittest.TestCase):
    def test_fetch_photos_keeps_attribution(self) -> None:
        photos = commons.fetch_photos(["Kyoto Station.jpg", "Kyoto Station.jpg"], request=fixtures.fake_request)
        photo = photos["Kyoto Station.jpg"]
        self.assertEqual(photo["author"], "Example Author")
        self.assertEqual(photo["author_url"], "https://commons.wikimedia.org/wiki/User:Example")
        self.assertEqual(photo["license"], "CC BY-SA 4.0")
        self.assertEqual(photo["caption_en"], "Kyoto Station at night")
        self.assertIsNone(photo["caption_ja"])
        self.assertTrue(photo["url_1920"].endswith("/1920px-Kyoto_Station.jpg"))

    def test_photos_without_license_or_author_are_dropped(self) -> None:
        page = fixtures.commons_page()
        del page["imageinfo"][0]["extmetadata"]["LicenseShortName"]
        self.assertIsNone(commons.parse_page(page))
        self.assertIsNone(commons.parse_page({"title": "File:x.jpg", "missing": True}))

    def test_captions_keep_japanese_as_the_base(self) -> None:
        both = {"ja": "<p>夜の京都駅</p>", "en": "Kyoto Station at night", "_type": "lang"}
        self.assertEqual(commons.captions(both), ("夜の京都駅", "Kyoto Station at night"))
        self.assertEqual(commons.captions({"en": "Kyoto Station", "_type": "lang"}), (None, "Kyoto Station"))
        self.assertEqual(commons.captions("京都駅のホーム"), ("京都駅のホーム", None))
        self.assertEqual(commons.captions("Platform 1"), (None, "Platform 1"))
        self.assertEqual(commons.captions({"ja": "Toyokawa station", "_type": "lang"}), (None, "Toyokawa station"))
        self.assertEqual(commons.captions({"ja": "Ushikubo", "en": "Ushikubo Station"}), (None, "Ushikubo Station"))
        self.assertEqual(commons.captions(None), (None, None))

    def test_multilingual_metadata_prefers_japanese(self) -> None:
        artist = {"Artist": {"value": {"en": "Someone", "ja": "誰か", "_type": "lang"}}}
        self.assertEqual(commons.meta(artist, "Artist"), "誰か")
        self.assertEqual(commons.meta({"Artist": {"value": {"de": "Jemand", "_type": "lang"}}}, "Artist"), "Jemand")
        self.assertIsNone(commons.meta({"Artist": {"value": {"_type": "lang"}}}, "Artist"))

    def test_small_photos_have_no_full_size_url(self) -> None:
        self.assertIsNone(commons.larger_thumb("https://x/960px-a.jpg", 1200))
        self.assertEqual(commons.text_and_link(None), (None, None))
        self.assertEqual(commons.text_and_link('<a href="https://a.example">A</a>'), ("A", "https://a.example"))

    def test_batches_hold_fifty_titles(self) -> None:
        calls: list[dict] = []

        def record(url: str, data: dict | None = None) -> dict:
            calls.append(data or {})
            return {"query": {"pages": []}}

        commons.fetch_photos([f"{n}.jpg" for n in range(120)], request=record)
        self.assertEqual([len(c["titles"].split("|")) for c in calls], [50, 50, 20])


class WebTests(unittest.TestCase):
    def error(self, code: int, retry_after: str | None = None) -> urllib.error.HTTPError:
        headers = {"Retry-After": retry_after} if retry_after else {}
        return urllib.error.HTTPError("https://x", code, "error", headers, io.BytesIO())

    def test_retries_on_rate_limit_then_succeeds(self) -> None:
        responses = [self.error(429, "7"), self.error(503), b'{"ok": true}']
        waits: list[float] = []

        def opener(request, timeout):
            self.assertEqual(request.get_header("User-agent"), web.USER_AGENT)
            item = responses.pop(0)
            if isinstance(item, Exception):
                raise item
            return item

        self.assertEqual(web.request_json("https://x", {"a": "b"}, opener, waits.append), {"ok": True})
        self.assertEqual(waits, [7.0, 20.0])

    def test_retries_after_a_timeout(self) -> None:
        responses: list = [TimeoutError("slow"), urllib.error.URLError("reset"), b'{"cut', b"[]"]
        waits: list[float] = []

        def opener(request, timeout):
            item = responses.pop(0)
            if isinstance(item, Exception):
                raise item
            return item

        self.assertEqual(web.request_json("https://x", None, opener, waits.append), [])
        self.assertEqual(waits, [1.0, 2.0, 4.0])

        def always_slow(request, timeout):
            raise TimeoutError("slow")

        with self.assertRaises(TimeoutError):
            web.request_json("https://x", None, always_slow, lambda _: None, attempts=2)

    def test_a_server_error_is_retried_for_minutes_before_giving_up(self) -> None:
        responses: list = [self.error(500), self.error(502), self.error(500), self.error(504), b"[]"]
        waits: list[float] = []

        def opener(request, timeout):
            item = responses.pop(0)
            if isinstance(item, Exception):
                raise item
            return item

        self.assertEqual(web.request_json("https://x", None, opener, waits.append), [])
        self.assertEqual(waits, [10.0, 20.0, 40.0, 80.0])

    def test_retries_when_the_answer_is_cut_off_or_the_connection_drops(self) -> None:
        responses: list = [http.client.IncompleteRead(b"x" * 10), ConnectionResetError("reset"), b"[]"]
        waits: list[float] = []

        def opener(request, timeout):
            item = responses.pop(0)
            if isinstance(item, Exception):
                raise item
            return item

        self.assertEqual(web.request_json("https://x", None, opener, waits.append), [])
        self.assertEqual(waits, [1.0, 2.0])

    def test_a_slow_source_can_wait_longer(self) -> None:
        timeouts: list[float] = []

        def opener(request, timeout):
            timeouts.append(timeout)
            return b"[]"

        web.request_json("https://x", None, opener, timeout=660.0)
        web.request_json("https://x", None, opener)
        self.assertEqual(timeouts, [660.0, web.TIMEOUT])

    def test_gives_up_on_client_errors_and_after_last_attempt(self) -> None:
        def forbidden(request, timeout):
            raise self.error(403)

        with self.assertRaises(urllib.error.HTTPError):
            web.request_json("https://x", None, forbidden, lambda _: None)

        def busy(request, timeout):
            raise self.error(503)

        with self.assertRaises(urllib.error.HTTPError):
            web.request_json("https://x", None, busy, lambda _: None, attempts=2)


if __name__ == "__main__":
    unittest.main()

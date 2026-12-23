import dataclasses
import threading
import unittest
from unittest import mock

import commons
import gallery
import places
import refresh
import web

from tests import fixtures, place_fixtures

FREE = "CC BY-SA 4.0"


def listing(name: str, page: int, user: str = "a", size: tuple[int, int] = (4000, 3000), mime: str = "image/jpeg"):
    return {"name": name, "page": page, "user": user, "size": size, "mime": mime}


class FakeCommons:
    def __init__(self, categories: dict[str, list[dict]], licenses: dict[str, str] | None = None) -> None:
        self.categories = categories
        self.licenses = licenses or {}
        self.asked: list[dict] = []
        self.lock = threading.Lock()

    def category_answer(self, title: str) -> dict:
        members = self.categories.get(title.removeprefix("Category:"))
        if members is None:
            return {"batchcomplete": True}
        pages = [{"pageid": 1, "ns": 14, "title": "Category:" + item["subcat"]} for item in members if "subcat" in item]
        pages += [
            {
                "pageid": item["page"],
                "ns": 6,
                "title": "File:" + item["name"],
                "imageinfo": [
                    {"width": item["size"][0], "height": item["size"][1], "mime": item["mime"], "user": item["user"]}
                ],
            }
            for item in members
            if "subcat" not in item
        ]
        return {"query": {"pages": sorted(pages, key=lambda page: page["title"])}}

    def file_page(self, name: str) -> dict:
        page = fixtures.commons_page()
        info = dict(page["imageinfo"][0])
        slug = name.replace(" ", "_")
        info["thumburl"] = f"https://upload.wikimedia.org/thumb/x/{slug}/960px-{slug}?utm_source=commons.wikimedia.org"
        info["descriptionurl"] = f"https://commons.wikimedia.org/wiki/File:{slug}"
        meta = dict(info["extmetadata"])
        meta["LicenseShortName"] = {"value": self.licenses.get(name, FREE)}
        info["extmetadata"] = meta
        return {"title": "File:" + name, "imageinfo": [info]}

    def __call__(self, url: str, data: dict | None = None) -> dict:
        data = data or {}
        if "commons" not in url:
            return fixtures.fake_request(url, data)
        with self.lock:
            self.asked.append(data)
        if "gcmtitle" in data:
            return self.category_answer(data["gcmtitle"])
        if "titles" in data:
            names = [title.removeprefix("File:") for title in data["titles"].split("|")]
            return {"query": {"pages": [self.file_page(name) for name in names]}}
        return fixtures.fake_request(url, data)


def owner(identifier: str, category: str | None, photo: str | None = None) -> dict:
    return {"id": identifier, "commons_category": category, "photo": photo}


class LicenseTests(unittest.TestCase):
    def test_only_free_licenses_pass(self) -> None:
        for name in ("CC BY-SA 4.0", "CC BY 2.0", "CC BY-SA 2.1 jp", "CC0", "Public domain"):
            self.assertTrue(commons.is_free({"LicenseShortName": {"value": name}}), name)
        for name in ("GFDL", "FAL", "Attribution", "No restrictions", "Copyrighted free use", ""):
            self.assertFalse(commons.is_free({"LicenseShortName": {"value": name}}), name)

    def test_a_file_marked_non_free_is_dropped(self) -> None:
        page = fixtures.commons_page()
        page["imageinfo"][0]["extmetadata"]["NonFree"] = {"value": "true"}
        self.assertIsNone(commons.parse_page(page))

    def test_a_gfdl_only_photo_is_dropped(self) -> None:
        page = fixtures.commons_page()
        page["imageinfo"][0]["extmetadata"]["LicenseShortName"] = {"value": "GFDL"}
        self.assertIsNone(commons.parse_page(page))

    def test_thumbnail_urls_carry_no_tracking_query(self) -> None:
        page = fixtures.commons_page()
        page["imageinfo"][0]["thumburl"] += "?utm_source=commons.wikimedia.org&utm_campaign=imageinfo"
        photo = commons.parse_page(page)
        self.assertEqual(
            photo["url_960"], "https://upload.wikimedia.org/thumb/a/ab/Kyoto_Station.jpg/960px-Kyoto_Station.jpg"
        )
        self.assertEqual(
            photo["url_1920"], "https://upload.wikimedia.org/thumb/a/ab/Kyoto_Station.jpg/1920px-Kyoto_Station.jpg"
        )


class CategoryTests(unittest.TestCase):
    def test_files_come_newest_page_first_with_the_subcategories(self) -> None:
        listed = [listing("a.jpg", 5), listing("b.jpg", 9), {"subcat": "Kyōto Station (2024)"}, listing("c.jpg", 7)]
        fake = FakeCommons({"Kyōto Station": listed})
        found = commons.category_members("Kyōto Station", fake)
        self.assertEqual([item["file"] for item in found["files"]], ["b.jpg", "c.jpg", "a.jpg"])
        self.assertEqual(found["subcats"], ["Kyōto Station (2024)"])
        self.assertEqual(fake.asked[0]["gcmtitle"], "Category:Kyōto Station")
        self.assertEqual(fake.asked[0]["gcmtype"], "file|subcat")

    def test_empty_or_invalid_category_has_no_files(self) -> None:
        self.assertEqual(commons.category_members("Nothing", FakeCommons({})), {"files": [], "subcats": []})
        invalid = {"error": {"code": "invalidtitle", "info": "Bad title"}}
        self.assertEqual(commons.category_members("<", lambda url, data=None: invalid), {"files": [], "subcats": []})

    def test_other_category_errors_stop_the_refresh(self) -> None:
        failure = {"error": {"code": "internal_api_error", "info": "boom"}}
        with self.assertRaisesRegex(commons.CommonsError, "Kyōto Station"):
            commons.category_members("Kyōto Station", lambda url, data=None: failure)

    def test_maxlag_is_waited_out(self) -> None:
        answers = [{"error": {"code": "maxlag"}}, {"error": {"code": "maxlag"}}, {"query": {"pages": []}}]
        with mock.patch.object(commons, "pause") as pause:
            found = commons.category_members("X", lambda url, data=None: answers.pop(0))
        self.assertEqual(found, {"files": [], "subcats": []})
        self.assertEqual([call.args[0] for call in pause.call_args_list], [5.0, 10.0])

    def test_maxlag_that_never_clears_stops_the_refresh(self) -> None:
        with mock.patch.object(commons, "pause") as pause, self.assertRaisesRegex(commons.CommonsError, "maxlag"):
            commons.fetch_photos(["a.jpg"], lambda url, data=None: {"error": {"code": "maxlag"}})
        self.assertEqual(len(pause.call_args_list), len(commons.MAXLAG_WAITS))

    def test_parallel_batches_find_the_same_photos(self) -> None:
        names = [f"{n}.jpg" for n in range(130)]
        serial = commons.fetch_photos(names, FakeCommons({}))
        parallel = commons.fetch_photos(names, FakeCommons({}), workers=4)
        self.assertEqual(serial, parallel)
        self.assertEqual(len(parallel), 130)


class SelectionTests(unittest.TestCase):
    def candidate(self, name: str, size=(4000, 3000), mime="image/jpeg") -> dict:
        return {"file": name, "page": 1, "width": size[0], "height": size[1], "mime": mime, "user": "a"}

    def test_drawings_small_odd_and_vector_files_are_left_out(self) -> None:
        kind = gallery.STATION
        self.assertTrue(gallery.usable(self.candidate("Kyoto Station 2024.jpg"), kind))
        self.assertTrue(gallery.usable(self.candidate("Pagoda.jpg", (3000, 4000)), kind))
        for name in ("JR Kyoto Line map.png", "京都駅構内図.jpg", "JR West logo.png", "Track diagram.jpg"):
            self.assertFalse(gallery.usable(self.candidate(name), kind), name)
        self.assertFalse(gallery.usable(self.candidate("Small.jpg", (1000, 750)), kind))
        self.assertFalse(gallery.usable(self.candidate("Panorama.jpg", (9000, 2000)), kind))
        self.assertFalse(gallery.usable(self.candidate("Tower.jpg", (1500, 4000)), kind))
        self.assertFalse(gallery.usable(self.candidate("Line.svg", mime="image/svg+xml"), kind))
        self.assertFalse(gallery.usable(self.candidate("Zero.jpg", (2000, 0)), kind))

    def test_boards_tickets_and_signs_are_left_out(self) -> None:
        names = (
            "JR西日本北新地駅発車標 1番乗り場.jpg",
            "Nishi-Akashi Station platform ticket 20191115.jpg",
            "JR西日本北新地駅西改札内男性トイレ案内図.jpg",
            "Nishi-Akashi Station Shinkansen station sign 2019-11-15.jpg",
            "SN-Nishi-Akashi-station-name-board.jpg",
            "須磨駅 時刻表.jpg",
        )
        for name in names:
            self.assertFalse(gallery.usable(self.candidate(name), gallery.STATION), name)
            self.assertFalse(gallery.usable(self.candidate(name), gallery.PLACE), name)
        self.assertTrue(gallery.usable(self.candidate("JR西日本須磨駅北口.jpg"), gallery.STATION))

    def test_other_companies_and_machines_are_left_out_of_stations(self) -> None:
        for name in ("阪神西九条駅2番線ホーム.jpg", "Hankyu Umeda Station.jpg", "阪神西九条駅東改札口精算機.jpg"):
            self.assertFalse(gallery.usable(self.candidate(name), gallery.STATION), name)
        self.assertTrue(gallery.usable(self.candidate("Home Door at JR Nishi-Kujo Station.jpg"), gallery.STATION))
        self.assertTrue(gallery.usable(self.candidate("阪神タイガース.jpg"), gallery.PLACE))

    def test_theme_park_miniatures_are_left_out_of_places(self) -> None:
        for name in ("LEGOLAND Japan - 53401098644.jpg", "Miniland Kyoto.jpg", "東武ワールドスクウェア 東寺.jpg"):
            self.assertFalse(gallery.usable(self.candidate(name), gallery.PLACE), name)
        self.assertTrue(gallery.usable(self.candidate("Toji 2015.jpg"), gallery.PLACE))

    def test_a_theme_park_keeps_the_photos_of_itself(self) -> None:
        files = [self.candidate("LEGOLAND Discovery Center Osaka.jpg")]
        park = {"id": "Q1", "name_ja": "レゴランド・ディスカバリー・センター大阪", "name_en": None}
        temple = {"id": "Q2", "name_ja": "東寺", "name_en": "Tō-ji"}
        self.assertEqual(gallery.shortlist(park, files, gallery.PLACE), ["LEGOLAND Discovery Center Osaka.jpg"])
        self.assertEqual(gallery.shortlist(temple, files, gallery.PLACE), [])

    def test_trains_are_left_out_of_stations_but_not_places(self) -> None:
        for name in ("223系 西明石駅.jpg", "JR West 225 series at Kyoto.jpg", "キハ40形.jpg", "E233 EMU.jpg"):
            self.assertFalse(gallery.usable(self.candidate(name), gallery.STATION), name)
        self.assertTrue(gallery.usable(self.candidate("223系 西明石駅.jpg"), gallery.PLACE))

    def test_wikidata_photo_leads_then_one_photo_per_uploader(self) -> None:
        candidates = [
            {"file": "new1.jpg", "user": "ann"},
            {"file": "new2.jpg", "user": "ann"},
            {"file": "lead.jpg", "user": "bob"},
            {"file": "old.jpg", "user": "cy"},
        ]
        self.assertEqual(gallery.ordered(["lead.jpg"], candidates), ["lead.jpg", "new1.jpg", "old.jpg", "new2.jpg"])
        self.assertEqual(gallery.ordered([], candidates[:2]), ["new1.jpg", "new2.jpg"])


class CollectTests(unittest.TestCase):
    def test_station_gets_its_lead_photo_and_up_to_four(self) -> None:
        members = [listing(f"K{n}.jpg", 100 - n, user=f"u{n}") for n in range(8)]
        fake = FakeCommons({"Kyōto Station": members})
        rows = gallery.collect([owner("Q1", "Kyōto Station", "Lead.jpg")], gallery.STATION, fake, workers=2)
        self.assertEqual(
            [(r["file"], r["position"]) for r in rows], [("Lead.jpg", 0), ("K0.jpg", 1), ("K1.jpg", 2), ("K2.jpg", 3)]
        )
        self.assertTrue(all(r["owner_id"] == "Q1" and r["author"] == "Example Author" for r in rows))

    def test_station_without_a_wikidata_photo_still_gets_photos(self) -> None:
        fake = FakeCommons({"Kagoshima Station": [listing("Kagoshima.jpg", 3), listing("Kagoshima 2.jpg", 2, "b")]})
        rows = gallery.collect([owner("Q2", "Kagoshima Station")], gallery.STATION, fake)
        self.assertEqual([(r["file"], r["position"]) for r in rows], [("Kagoshima.jpg", 0), ("Kagoshima 2.jpg", 1)])

    def test_unfree_files_are_skipped_and_spares_take_their_place(self) -> None:
        members = [listing(f"P{n}.jpg", 100 - n, user=f"u{n}") for n in range(7)]
        fake = FakeCommons({"Tō-ji": members}, {"P0.jpg": "GFDL", "P2.jpg": "FAL"})
        rows = gallery.collect([owner("Q70001", "Tō-ji")], gallery.PLACE, fake)
        self.assertEqual([r["file"] for r in rows], ["P1.jpg", "P3.jpg", "P4.jpg", "P5.jpg", "P6.jpg"])
        self.assertEqual([r["position"] for r in rows], [0, 1, 2, 3, 4])

    def test_owner_without_category_keeps_only_its_wikidata_photo(self) -> None:
        fake = FakeCommons({})
        rows = gallery.collect([owner("Q3", None, "Only.jpg"), owner("Q4", None)], gallery.STATION, fake)
        self.assertEqual([(r["owner_id"], r["file"]) for r in rows], [("Q3", "Only.jpg")])
        self.assertFalse(any("gcmtitle" in asked for asked in fake.asked))

    def test_a_shared_category_is_listed_once(self) -> None:
        fake = FakeCommons({"Shared": [listing("S.jpg", 1)]})
        rows = gallery.collect([owner("Q5", "Shared"), owner("Q6", "Shared")], gallery.STATION, fake)
        self.assertEqual([r["owner_id"] for r in rows], ["Q5", "Q6"])
        self.assertEqual(sum("gcmtitle" in asked for asked in fake.asked), 1)


class SubcategoryTests(unittest.TestCase):
    def test_a_category_with_only_subcategories_takes_photos_from_its_own(self) -> None:
        fake = FakeCommons(
            {
                "Kagoshima Station": [
                    {"subcat": "Kagoshima Station (2020)"},
                    {"subcat": "History of Kagoshima Station"},
                    {"subcat": "Kagoshima eki-mae Station"},
                ],
                "Kagoshima Station (2020)": [listing("K2020a.jpg", 9, "a"), listing("K2020b.jpg", 8, "b")],
                "History of Kagoshima Station": [listing("Old.jpg", 5)],
                "Kagoshima eki-mae Station": [listing("Tram.jpg", 5)],
            }
        )
        rows = gallery.collect([owner("Q874167", "Kagoshima Station")], gallery.STATION, fake)
        self.assertEqual([r["file"] for r in rows], ["K2020a.jpg", "K2020b.jpg"])
        asked = sorted(a["gcmtitle"] for a in fake.asked if "gcmtitle" in a)
        self.assertEqual(asked, ["Category:Kagoshima Station", "Category:Kagoshima Station (2020)"])

    def test_a_full_category_does_not_open_its_subcategories(self) -> None:
        members = [listing(f"F{n}.jpg", 10 - n, f"u{n}") for n in range(4)] + [{"subcat": "Full Station (2020)"}]
        fake = FakeCommons({"Full Station": members, "Full Station (2020)": [listing("Deep.jpg", 1)]})
        rows = gallery.collect([owner("Q1", "Full Station")], gallery.STATION, fake)
        self.assertEqual([r["file"] for r in rows], ["F0.jpg", "F1.jpg", "F2.jpg", "F3.jpg"])
        self.assertEqual(sum("gcmtitle" in a for a in fake.asked), 1)

    def test_a_file_in_both_levels_is_shown_once(self) -> None:
        fake = FakeCommons(
            {"Twice": [listing("Same.jpg", 3), {"subcat": "Twice (2021)"}], "Twice (2021)": [listing("Same.jpg", 3)]}
        )
        rows = gallery.collect([owner("Q2", "Twice")], gallery.STATION, fake)
        self.assertEqual([r["file"] for r in rows], ["Same.jpg"])


class PipelineTests(unittest.TestCase):
    def test_shown_stations_get_galleries_and_hidden_ones_their_lead_photo(self) -> None:
        stations = [
            {"id": "Q1", "status": "open", "parent_id": None, "lat": 35.0, "photo": "A.jpg", "commons_category": "A"},
            {"id": "Q2", "status": "closed", "parent_id": None, "lat": 35.0, "photo": "B.jpg", "commons_category": "B"},
        ]
        fake = FakeCommons({"A": [listing("A2.jpg", 2)], "B": [listing("B2.jpg", 2)]})
        rows = refresh.station_photos(stations, fake)
        self.assertEqual(
            [(r["owner_id"], r["file"], r["position"]) for r in rows],
            [("Q1", "A.jpg", 0), ("Q1", "A2.jpg", 1), ("Q2", "B.jpg", 0)],
        )
        self.assertEqual(sorted(asked["gcmtitle"] for asked in fake.asked if "gcmtitle" in asked), ["Category:A"])

    def test_places_ask_wikidata_for_their_commons_category(self) -> None:
        query = places.places_query(["Q1"], {"world_heritage": [], "national_treasure": []}, [])
        self.assertIn("OPTIONAL { ?p wdt:P373 ?commons }", query)
        self.assertIn("(SAMPLE(?commons) AS ?commonsCategory)", query)
        binding = place_fixtures.place("Q9", "寺", (35.0, 135.0), commonsCategory="To-ji")
        self.assertEqual(places.parse_place(binding, "temple")["commons_category"], "To-ji")
        self.assertNotIn("commons_category", places.kept(places.parse_place(binding, "temple")))

    def test_place_photos_come_from_the_place_category(self) -> None:
        toji = dict(place_fixtures.TOJI, commonsCategory={"value": "Tō-ji"})
        fake = FakeCommons({"Tō-ji": [listing("To-ji gate.jpg", 4, "z")]})
        with mock.patch.dict(place_fixtures.PLACES, {"Buddhist temple": [toji]}):
            new = refresh.collect(fixtures.SECTIONS, fixtures.OTHER_STATIONS, request=fake)
        photos = [(p["owner_id"], p["file"], p["position"]) for p in new["place_photos"]]
        self.assertEqual(photos, [("Q70001", "To-ji pagoda.jpg", 0), ("Q70001", "To-ji gate.jpg", 1)])

    def test_coverage_counts_photos_as_well_as_stations_with_one(self) -> None:
        stations = [{"id": q, "status": "open", "parent_id": None, "lat": 35.0} for q in ("Q1", "Q2", "Q3")]
        with mock.patch.dict(refresh.COVERAGE_FIELDS, clear=True):
            result = refresh.counts(stations, {"Q1": 4, "Q2": 1}, set(), set())
        self.assertEqual((result["photo"], result["photos"]), (2, 5))


def kept_rows(owner_id: str, names: list[str]) -> list[dict]:
    return [{"owner_id": owner_id, "file": name, "position": index} for index, name in enumerate(names)]


class CarryTests(unittest.TestCase):
    def test_a_full_gallery_is_kept_without_listing_its_category(self) -> None:
        fake = FakeCommons({"Kyōto Station": [listing("Newer.jpg", 99, "z")]})
        previous = kept_rows("Q1", ["Lead.jpg", "B.jpg", "C.jpg", "D.jpg"])
        rows = gallery.collect([owner("Q1", "Kyōto Station", "Lead.jpg")], gallery.STATION, fake, previous)
        self.assertEqual([r["file"] for r in rows], ["Lead.jpg", "B.jpg", "C.jpg", "D.jpg"])
        self.assertFalse(any("gcmtitle" in asked for asked in fake.asked))

    def test_a_kept_photo_that_lost_its_free_license_is_dropped(self) -> None:
        fake = FakeCommons({}, {"C.jpg": "GFDL"})
        previous = kept_rows("Q1", ["A.jpg", "B.jpg", "C.jpg", "D.jpg"])
        rows = gallery.collect([owner("Q1", "Kyōto Station")], gallery.STATION, fake, previous)
        self.assertEqual([(r["file"], r["position"]) for r in rows], [("A.jpg", 0), ("B.jpg", 1), ("D.jpg", 2)])

    def test_a_short_or_outdated_gallery_is_picked_again(self) -> None:
        fake = FakeCommons({"K": [listing("New.jpg", 9, "n")]})
        short = kept_rows("Q1", ["A.jpg"])
        rows = gallery.collect([owner("Q1", "K", "A.jpg")], gallery.STATION, fake, short)
        self.assertEqual([r["file"] for r in rows], ["A.jpg", "New.jpg"])
        moved = kept_rows("Q2", ["Old lead.jpg", "B.jpg", "C.jpg", "D.jpg"])
        rows = gallery.collect([owner("Q2", "K", "New lead.jpg")], gallery.STATION, FakeCommons({"K": []}), moved)
        self.assertEqual([r["file"] for r in rows], ["New lead.jpg"])

    def test_refresh_hands_the_previous_photos_to_the_galleries(self) -> None:
        first = refresh.collect(fixtures.SECTIONS, fixtures.OTHER_STATIONS, request=fixtures.fake_request)
        kyoto = [row for row in first["photos"] if row["owner_id"] == "Q801551"]
        previous = {"photos": kept_rows("Q801551", ["Kyoto Station.jpg", "K2.jpg", "K3.jpg", "K4.jpg"])}
        fake = FakeCommons({})
        new = refresh.collect(fixtures.SECTIONS, fixtures.OTHER_STATIONS, request=fake, previous=previous)
        after = [row["file"] for row in new["photos"] if row["owner_id"] == "Q801551"]
        self.assertEqual([row["file"] for row in kyoto], ["Kyoto Station.jpg"])
        self.assertEqual(after, ["Kyoto Station.jpg", "K2.jpg", "K3.jpg", "K4.jpg"])


class ThrottleTests(unittest.TestCase):
    def test_requests_are_spaced_by_the_interval(self) -> None:
        now = [100.0]
        waits: list[float] = []

        def sleep(seconds: float) -> None:
            waits.append(seconds)
            now[0] += seconds

        throttle = web.Throttle(lambda url, data=None: {"url": url}, 0.5, clock=lambda: now[0], sleep=sleep)
        for _ in range(3):
            self.assertEqual(throttle("https://x"), {"url": "https://x"})
        now[0] += 5
        throttle("https://x")
        self.assertEqual(waits, [0.5, 0.5])

    def test_commons_stays_under_the_anonymous_limit(self) -> None:
        self.assertLessEqual(commons.REQUESTS_PER_MINUTE, 200)
        self.assertAlmostEqual(commons.throttled.interval, 60 / commons.REQUESTS_PER_MINUTE)


class BudgetTests(unittest.TestCase):
    def test_owners_with_fewest_photos_are_listed_first_and_the_rest_wait(self) -> None:
        kind = dataclasses.replace(gallery.STATION, budget=1)
        fake = FakeCommons({name: [listing(f"{name}-new.jpg", 9, "n")] for name in ("A", "B", "C")})
        previous = kept_rows("Q1", ["A1.jpg", "A2.jpg"])
        owners = [owner("Q1", "A", "A1.jpg"), owner("Q2", "B", "B lead.jpg"), owner("Q3", "C")]
        rows = gallery.collect(owners, kind, fake, previous)
        listed = sorted(a["gcmtitle"] for a in fake.asked if "gcmtitle" in a)
        self.assertEqual(listed, ["Category:B"])
        self.assertEqual(
            [(r["owner_id"], r["file"]) for r in rows],
            [("Q1", "A1.jpg"), ("Q1", "A2.jpg"), ("Q2", "B lead.jpg"), ("Q2", "B-new.jpg")],
        )

    def test_subcategories_stay_within_the_budget(self) -> None:
        wanted = {"A": ["A (2020)", "A (2021)"], "B": ["B (2020)"], "C": ["C (2020)"]}
        self.assertEqual(gallery.capped(wanted, 3), {"A": ["A (2020)", "A (2021)"], "B": ["B (2020)"]})
        self.assertEqual(gallery.capped(wanted, 1), {})

    def test_the_default_budgets_fit_the_workflow_timeout(self) -> None:
        minutes = (gallery.STATION.budget + gallery.PLACE.budget) / commons.REQUESTS_PER_MINUTE
        self.assertLess(minutes, 60)

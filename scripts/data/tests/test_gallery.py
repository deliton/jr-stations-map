import threading
import unittest
from unittest import mock

import commons
import gallery
import places
import refresh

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
        pages = [
            {
                "pageid": item["page"],
                "title": "File:" + item["name"],
                "imageinfo": [
                    {"width": item["size"][0], "height": item["size"][1], "mime": item["mime"], "user": item["user"]}
                ],
            }
            for item in members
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
    def test_files_come_newest_page_first(self) -> None:
        fake = FakeCommons({"Kyōto Station": [listing("a.jpg", 5), listing("b.jpg", 9), listing("c.jpg", 7)]})
        files = commons.category_files("Kyōto Station", fake)
        self.assertEqual([item["file"] for item in files], ["b.jpg", "c.jpg", "a.jpg"])
        self.assertEqual(fake.asked[0]["gcmtitle"], "Category:Kyōto Station")
        self.assertEqual(fake.asked[0]["gcmtype"], "file")

    def test_empty_or_invalid_category_has_no_files(self) -> None:
        self.assertEqual(commons.category_files("Nothing", FakeCommons({})), [])
        invalid = {"error": {"code": "invalidtitle", "info": "Bad title"}}
        self.assertEqual(commons.category_files("<", lambda url, data=None: invalid), [])

    def test_other_category_errors_stop_the_refresh(self) -> None:
        failure = {"error": {"code": "internal_api_error", "info": "boom"}}
        with self.assertRaisesRegex(commons.CommonsError, "Kyōto Station"):
            commons.category_files("Kyōto Station", lambda url, data=None: failure)

    def test_maxlag_is_waited_out(self) -> None:
        answers = [{"error": {"code": "maxlag"}}, {"error": {"code": "maxlag"}}, {"query": {"pages": []}}]
        with mock.patch.object(commons, "pause") as pause:
            self.assertEqual(commons.category_files("X", lambda url, data=None: answers.pop(0)), [])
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
        self.assertEqual(gallery.ordered("lead.jpg", candidates), ["lead.jpg", "new1.jpg", "old.jpg", "new2.jpg"])
        self.assertEqual(gallery.ordered(None, candidates[:2]), ["new1.jpg", "new2.jpg"])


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

import contextlib
import io
import json
import tempfile
import unittest
from pathlib import Path
from unittest import mock

import dataset
import gallery
import photo_rules
import refresh

from tests import fixtures, place_fixtures
from tests.test_gallery import FakeCommons, kept_rows, listing, owner


def rule(**fields) -> dict:
    return {"name_ja": "寺", "why": "looked at"} | fields


def files(rows: list[dict]) -> list[str]:
    return [row["file"] for row in rows]


class RuleFileTests(unittest.TestCase):
    def load(self, content: dict) -> dict:
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "rules.json"
            path.write_text(json.dumps({"photos": content}), encoding="utf-8")
            return photo_rules.load(path)

    def test_a_rule_needs_a_reason_and_a_name(self) -> None:
        for broken in ({"add": ["A.jpg"], "name_ja": "寺"}, {"add": ["A.jpg"], "why": "looked at"}):
            with self.assertRaisesRegex(photo_rules.PhotoRulesError, "Q1 needs name_ja and why"):
                self.load({"Q1": broken})

    def test_a_rule_only_adds_or_drops_files(self) -> None:
        for broken in (rule(), rule(add=["A.jpg"], url="https://example.com/a.jpg")):
            with self.assertRaisesRegex(photo_rules.PhotoRulesError, "add or drop files and nothing else"):
                self.load({"Q1": broken})
        with self.assertRaisesRegex(photo_rules.PhotoRulesError, "same file"):
            self.load({"Q1": rule(add=["A.jpg"], drop=["A.jpg"])})
        self.assertEqual(self.load({"Q1": rule(add=["A.jpg"])})["Q1"]["add"], ["A.jpg"])

    def test_no_photo_that_a_shipped_rule_drops_is_in_the_data(self) -> None:
        data = dataset.load(Path(__file__).parents[3] / "data")
        shown = {(row["owner_id"], row["file"]) for row in [*data["photos"], *data["place_photos"]]}
        dropped = {(owner, name) for owner, shipped in photo_rules.load().items() for name in shipped.get("drop", [])}
        self.assertEqual(shown & dropped, set())


class GalleryRuleTests(unittest.TestCase):
    def collect(self, item: dict, fields: dict, fake: FakeCommons, previous: list[dict] = ()) -> list[str]:
        ruled = photo_rules.apply([item], {item["id"]: rule(**fields)})
        return files(gallery.collect(ruled, gallery.PLACE, fake, previous))

    def test_added_photos_reach_a_place_with_no_photo_and_no_category(self) -> None:
        self.assertEqual(
            self.collect(owner("Q1", None), {"add": ["B.jpg", "A.jpg"]}, FakeCommons({})), ["B.jpg", "A.jpg"]
        )

    def test_added_photos_follow_the_lead_photo_and_come_before_the_category(self) -> None:
        fake = FakeCommons({"K": [listing("New.jpg", 9), listing("A.jpg", 8)]})
        self.assertEqual(
            self.collect(owner("Q1", "K", "Lead.jpg"), {"add": ["A.jpg"]}, fake), ["Lead.jpg", "A.jpg", "New.jpg"]
        )

    def test_a_dropped_photo_never_comes_back(self) -> None:
        fake = FakeCommons({"K": [listing("Wrong.jpg", 9), listing("Right.jpg", 8)]})
        self.assertEqual(self.collect(owner("Q1", "K", "Wrong.jpg"), {"drop": ["Wrong.jpg"]}, fake), ["Right.jpg"])
        previous = kept_rows("Q1", ["A.jpg", "B.jpg", "Wrong.jpg", "D.jpg", "E.jpg"])
        self.assertNotIn("Wrong.jpg", self.collect(owner("Q1", "K"), {"drop": ["Wrong.jpg"]}, fake, previous))

    def test_a_dropped_photo_stays_out_while_its_category_waits_for_a_later_run(self) -> None:
        ruled = photo_rules.ruled(owner("Q1", "K", "Lead.jpg"), rule(add=["New.jpg"], drop=["Wrong.jpg"]))
        before = {"Q1": gallery.allowed(ruled, ["Lead.jpg", "Wrong.jpg", "B.jpg"])}
        self.assertEqual(gallery.pick(ruled, {}, before, gallery.PLACE), ["Lead.jpg", "New.jpg", "B.jpg"])

    def test_a_full_gallery_with_its_added_photos_is_kept(self) -> None:
        fake = FakeCommons({"K": [listing("Newer.jpg", 99)]})
        names = ["Lead.jpg", "A.jpg", "C.jpg", "D.jpg", "E.jpg"]
        self.assertEqual(
            self.collect(owner("Q1", "K", "Lead.jpg"), {"add": ["A.jpg"]}, fake, kept_rows("Q1", names)), names
        )
        self.assertFalse(any("gcmtitle" in asked for asked in fake.asked))

    def test_an_added_photo_without_a_free_license_is_left_out(self) -> None:
        fake = FakeCommons({}, {"A.jpg": "GFDL"})
        self.assertEqual(self.collect(owner("Q1", None), {"add": ["A.jpg", "B.jpg"]}, fake), ["B.jpg"])


class RefreshRuleTests(unittest.TestCase):
    def test_a_refresh_follows_the_rules_for_stations_and_places(self) -> None:
        rules = {
            "Q801551": rule(add=["Hall.jpg"]),
            "Q70001": rule(drop=["To-ji pagoda.jpg"], add=["Gate.jpg"]),
            "Q70002": rule(add=["Tower.jpg"]),
        }
        with mock.patch.object(photo_rules, "load", return_value=rules):
            new = refresh.collect(fixtures.SECTIONS, fixtures.OTHER_STATIONS, request=FakeCommons({}))
        stations = [row for row in new["photos"] if row["owner_id"] == "Q801551"]
        self.assertEqual(files(stations), ["Kyoto Station.jpg", "Hall.jpg"])
        places = {(row["owner_id"], row["file"]) for row in new["place_photos"]}
        self.assertIn(("Q70001", "Gate.jpg"), places)
        self.assertIn(("Q70002", "Tower.jpg"), places)
        self.assertNotIn(("Q70001", "To-ji pagoda.jpg"), places)
        self.assertEqual(place_fixtures.TOJI["p"], place_fixtures.entity("Q70001"))


class UpdateTests(unittest.TestCase):
    def test_the_command_changes_only_the_owners_that_have_a_rule(self) -> None:
        row = {"url_960": "x", "author": "Kept author"}
        data = {
            "stations": [{"id": "Q1"}],
            "places": [{"id": "Q2"}, {"id": "Q3"}, {"id": "Q4"}],
            "photos": [row | {"owner_id": "Q1", "file": "S.jpg", "position": 0}],
            "place_photos": [
                row | {"owner_id": "Q2", "file": name, "position": index}
                for index, name in enumerate(["Lead.jpg", "Wrong.jpg", "Last.jpg"])
            ]
            + [row | {"owner_id": "Q3", "file": "Other.jpg", "position": 0}],
        }
        rules = {"Q2": rule(add=["New.jpg"], drop=["Wrong.jpg"]), "Q4": rule(add=["First.jpg", "Gone.jpg"])}
        with tempfile.TemporaryDirectory() as folder:
            for name, content in data.items():
                dataset.write(Path(folder), name, content)
            fake = FakeCommons({}, {"Gone.jpg": "GFDL"})
            loaded = mock.patch.object(photo_rules, "load", return_value=rules)
            with loaded, contextlib.redirect_stdout(io.StringIO()) as printed:
                self.assertEqual(photo_rules.main(["--data", folder], fake), 0)
            after = dataset.load(Path(folder))
        self.assertEqual(after["photos"], data["photos"])
        self.assertEqual(
            [(photo["owner_id"], photo["file"], photo["position"]) for photo in after["place_photos"]],
            [
                ("Q2", "Lead.jpg", 0),
                ("Q2", "New.jpg", 1),
                ("Q2", "Last.jpg", 2),
                ("Q3", "Other.jpg", 0),
                ("Q4", "First.jpg", 0),
            ],
        )
        self.assertEqual(after["place_photos"][2]["author"], "Kept author")
        self.assertIn("missing: ['Gone.jpg']", printed.getvalue())

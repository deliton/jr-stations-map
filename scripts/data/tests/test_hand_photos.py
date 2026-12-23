import contextlib
import io
import tempfile
import unittest
from pathlib import Path
from unittest import mock

import dataset
import hand_photos
import photo_rules

from tests.test_gallery import FakeCommons
from tests.test_photo_rules import rule


class UpdateTests(unittest.TestCase):
    def test_the_command_changes_only_the_owners_that_have_a_rule(self) -> None:
        row = {"url_960": "x", "author": "Kept author"}
        data = {
            "stations": [{"id": "Q1", "operators": ["jr-east"]}, {"id": "Q9", "operators": ["jr-west"]}],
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
            dataset.write(Path(folder), "coverage", {name: {"stations": 2} for name in ("all", "jr-west")})
            for name, content in data.items():
                dataset.write(Path(folder), name, content)
            fake = FakeCommons({}, {"Gone.jpg": "GFDL"})
            loaded = mock.patch.object(photo_rules, "load", return_value=rules)
            with loaded, contextlib.redirect_stdout(io.StringIO()) as printed:
                self.assertEqual(hand_photos.main(["--data", folder], fake), 0)
            after = dataset.load(Path(folder))
        self.assertEqual(after["photos"], data["photos"])
        self.assertEqual(
            after["coverage"],
            {"all": {"stations": 2, "photo": 1, "photos": 1}, "jr-west": {"stations": 2, "photo": 0, "photos": 0}},
        )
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

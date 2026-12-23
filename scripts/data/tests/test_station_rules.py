import json
import sqlite3
import unittest
from collections import Counter
from pathlib import Path

import dataset
import line_rules
import service
import station_rules
import wikidata

ROOT = Path(__file__).resolve().parents[3]
DATABASE = ROOT / "JRStationsMap" / "Stations" / "jr-stations.sqlite"


def station(identifier: str, status: str = "open") -> dict:
    return {"id": identifier, "status": status, "name_kana": None, "opened_on": "1889-01-01", "service": "passenger"}


class StationRuleTests(unittest.TestCase):
    def test_a_station_without_trains_is_suspended_and_a_closed_one_stays_closed(self) -> None:
        rules = {"corrections": [], "suspended": [{"station": "Q1"}, {"station": "Q2"}], "closed": [{"station": "Q3"}]}
        found = station_rules.corrected([station("Q1"), station("Q2", "closed"), station("Q3"), station("Q4")], rules)
        self.assertEqual([one["status"] for one in found], ["suspended", "closed", "closed", "open"])

    def test_a_correction_replaces_only_the_fields_it_names(self) -> None:
        corrections = [
            {"station": "Q1", "set": {"opened_on": "1904-03-29"}},
            {"station": "Q1", "set": {"name_kana": "か"}},
        ]
        found = station_rules.with_fields([station("Q1"), station("Q2")], corrections)
        self.assertEqual((found[0]["opened_on"], found[0]["name_kana"]), ("1904-03-29", "か"))
        self.assertEqual(found[1], station("Q2"))

    def test_a_bus_stop_is_not_a_station_for_passengers_of_the_railway(self) -> None:
        found = station_rules.with_buses([station("Q1"), station("Q2")], [{"station": "Q1"}])
        self.assertEqual([service.is_passenger(one) for one in found], [False, True])

    def test_a_state_of_use_that_has_ended_is_not_asked_for(self) -> None:
        query = wikidata.stations_query("Q1")
        self.assertIn("?stateStatement ps:P5817 ?state ; a wikibase:BestRank", query)
        self.assertIn("FILTER NOT EXISTS { ?stateStatement pq:P582 ?stateStatementEnd", query)


class BundledStationRuleTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.rules = station_rules.load()
        cls.data = dataset.load(ROOT / "data")
        cls.stations = {one["id"]: one for one in cls.data["stations"]}

    def test_every_rule_has_a_source(self) -> None:
        for section in ("numbers", "wrong_numbers", "closed", "interchanges", "suspended", "brt"):
            for entry in self.rules[section]:
                with self.subTest(section=section, station=entry["name_ja"]):
                    self.assertTrue(self.rules["sources"][entry["source"]].startswith("https://"))
        for entry in self.rules["corrections"]:
            self.assertTrue(entry["source"].startswith("https://"), entry["name_ja"])

    def test_every_correction_reaches_the_data(self) -> None:
        for entry in self.rules["corrections"]:
            with self.subTest(station=entry["name_ja"]):
                shown = {field: self.stations[entry["station"]][field] for field in entry["set"]}
                self.assertEqual(shown, entry["set"])

    def test_stations_in_use_are_shown_and_stations_without_trains_are_not(self) -> None:
        for identifier in ("Q11387344", "Q4918794", "Q4919392", "Q7850217", "Q4919398", "Q4919388"):
            self.assertEqual(self.stations[identifier]["status"], "open", identifier)
        for entry in self.rules["suspended"]:
            self.assertNotEqual(self.stations[entry["station"]]["status"], "open", entry["name_ja"])
        for entry in self.rules["brt"]:
            self.assertEqual(self.stations[entry["station"]]["service"], "brt", entry["name_ja"])

    def test_no_two_stations_of_a_line_share_a_number(self) -> None:
        shared = []
        for line in self.data["lines"]:
            counts = Counter(row["code"] for row in line["stations"] if row["code"])
            shared += [(line["name_ja"], code) for code, times in counts.items() if times > 1]
        self.assertEqual(shared, [])

    def test_the_numbered_lines_of_the_audit_have_no_gaps(self) -> None:
        named = {(line["name_ja"], line["operator"]): line for line in self.data["lines"]}
        for name in ("阪和線", "湖西線", "北陸本線", "宇野線"):
            rows = named[name, "jr-west"]["stations"]
            missing = [row["station"] for row in rows if row["branch"] is None and not row["code"]]
            self.assertEqual(missing, [], name)

    def test_every_shown_station_has_a_reading_an_english_name_and_a_year(self) -> None:
        connection = sqlite3.connect(f"file:{DATABASE}?mode=ro", uri=True)
        try:
            rows = connection.execute(
                "SELECT name_ja FROM station WHERE status = 'open' AND parent_id IS NULL "
                "AND (name_kana IS NULL OR name_en IS NULL OR opened_on IS NULL)"
            ).fetchall()
        finally:
            connection.close()
        self.assertEqual(rows, [])

    def test_the_colours_of_jr_central_come_from_its_map(self) -> None:
        rules = json.loads(line_rules.RULES.read_text(encoding="utf-8"))["colors"]
        colours = {line["name_ja"]: line["color"] for line in self.data["lines"] if line["operator"] == "jr-central"}
        for entry in rules.values():
            if "jr-central" in entry["source"] and entry["name_ja"] in colours:
                self.assertEqual(colours[entry["name_ja"]], entry["color"], entry["name_ja"])


if __name__ == "__main__":
    unittest.main()

import copy
import sqlite3
import tempfile
import unittest
from pathlib import Path
from unittest import mock

import commons
import dataset
import history
import popular
import refresh
import wikidata
import wikidata_lines

from tests import fixtures
from tests.fixtures import ENTITY_PREFIX, OPERATOR_QIDS, entity

WEST = OPERATOR_QIDS["jr-west"]


def world(stations=None, fates=None, commons_error=False):
    def request(url: str, data: dict | None = None) -> dict:
        if "commons" in url and commons_error:
            return {"error": {"code": "maxlag", "info": "Waiting for a database server"}}
        query = (data or {}).get("query", "")
        if "owl:sameAs" in query:
            return {"results": {"bindings": fates or []}}
        if stations is not None and "wdt:P31/wdt:P279*" in query and f"wd:{WEST} " in query:
            return {"results": {"bindings": stations}}
        return fixtures.fake_request(url, data)

    return request


def fate(station: str, **cells: str) -> dict:
    return {"s": entity(station), **{name: {"value": text} for name, text in cells.items()}}


class ChangesTests(unittest.TestCase):
    def setUp(self) -> None:
        self.folder = tempfile.TemporaryDirectory()
        self.root = Path(self.folder.name)
        self.data = self.root / "data"
        self.database = self.root / "jr-stations.sqlite"
        first = refresh.collect(
            fixtures.SECTIONS, fixtures.OTHER_STATIONS, request=fixtures.fake_request, locate=fixtures.locate
        )
        refresh.refresh(self.data, self.database, "2027-01-01", first, "N02-26")

    def tearDown(self) -> None:
        self.folder.cleanup()

    def month(self, today: str, max_loss: float = 1.0, **sources) -> tuple[bool, str]:
        request = world(**sources)
        new = refresh.collect(fixtures.SECTIONS, fixtures.OTHER_STATIONS, request=request, locate=fixtures.locate)
        old = dataset.load(self.data)["stations"]
        new["stations"] = history.carry(old, new, today, request, max_loss)
        return refresh.refresh(self.data, self.database, today, new, "N02-26")

    def row(self, station: str) -> tuple:
        connection = sqlite3.connect(self.database)
        try:
            sql = "SELECT status, missing_since, replaced_by FROM station WHERE id = ?"
            return connection.execute(sql, (station,)).fetchone()
        finally:
            connection.close()

    def without_nishi(self) -> list[dict]:
        return [fixtures.KYOTO, fixtures.OLD_STOP, fixtures.HIGASHI]

    def test_a_station_missing_from_wikidata_is_kept_as_removed(self) -> None:
        changed, report = self.month("2027-02-01", stations=self.without_nishi())
        self.assertTrue(changed)
        self.assertIn("- changed: Q7 西駅 (missing_since, status)", report)
        self.assertEqual(self.row("Q7"), ("removed", "2027-02-01", None))
        changed, _ = self.month("2027-03-01", stations=self.without_nishi())
        self.assertFalse(changed)
        self.assertEqual(self.row("Q7"), ("removed", "2027-02-01", None))

    def test_a_station_that_comes_back_takes_its_source_status_again(self) -> None:
        self.month("2027-02-01", stations=self.without_nishi())
        self.month("2027-03-01")
        self.assertEqual(self.row("Q7"), ("open", None, None))
        self.assertNotIn("missing_since", next(s for s in dataset.read(self.data, "stations", []) if s["id"] == "Q7"))

    def test_a_merged_item_points_to_the_item_that_replaced_it(self) -> None:
        self.month("2027-02-01", stations=self.without_nishi(), fates=[fate("Q7", target=ENTITY_PREFIX + "Q8")])
        self.assertEqual(self.row("Q7"), ("merged", "2027-02-01", "Q8"))

    def test_a_station_handed_to_another_operator_is_kept_as_transferred(self) -> None:
        ended = fate("Q7", operator=ENTITY_PREFIX + WEST, end="2029-03-01T00:00:00Z", rank="NormalRank")
        self.month("2027-02-01", stations=self.without_nishi(), fates=[ended])
        self.assertEqual(self.row("Q7"), ("transferred", "2027-02-01", None))

    def test_a_deprecated_jr_operator_also_counts_as_transferred(self) -> None:
        deprecated = fate("Q7", operator=ENTITY_PREFIX + WEST, rank="http://wikiba.se/ontology#DeprecatedRank")
        self.month("2027-02-01", stations=self.without_nishi(), fates=[deprecated])
        self.assertEqual(self.row("Q7"), ("transferred", "2027-02-01", None))

    def test_a_station_closed_and_dropped_at_once_is_kept_as_closed(self) -> None:
        closed = fate("Q7", closed="2028-03-14T00:00:00Z", operator=ENTITY_PREFIX + WEST, end="2028-03-14T00:00:00Z")
        self.month("2027-02-01", stations=self.without_nishi(), fates=[closed])
        self.assertEqual(self.row("Q7"), ("closed", "2027-02-01", None))

    def test_a_company_that_comes_back_empty_stops_the_refresh(self) -> None:
        before = (self.data / "stations.json").read_text()
        with self.assertRaisesRegex(history.LossError, "jr-west 2 of 4"):
            self.month("2027-02-01", max_loss=history.MAX_LOSS, stations=[fixtures.KYOTO])
        self.assertEqual((self.data / "stations.json").read_text(), before)

    def test_explained_losses_do_not_count_toward_the_limit(self) -> None:
        fates = [fate("Q7", target=ENTITY_PREFIX + "Q8")]
        self.month("2027-02-01", max_loss=history.MAX_LOSS, stations=self.without_nishi(), fates=fates)
        self.assertEqual(self.row("Q7"), ("merged", "2027-02-01", "Q8"))

    def test_a_station_already_missing_is_not_counted_again(self) -> None:
        self.month("2027-02-01", stations=self.without_nishi())
        self.month("2027-03-01", max_loss=history.MAX_LOSS, stations=self.without_nishi())
        self.assertEqual(self.row("Q7"), ("removed", "2027-02-01", None))

    def test_a_commons_error_stops_the_refresh(self) -> None:
        with mock.patch.object(commons, "pause") as pause, self.assertRaisesRegex(commons.CommonsError, "maxlag"):
            refresh.collect(
                fixtures.SECTIONS, fixtures.OTHER_STATIONS, request=world(commons_error=True), locate=fixtures.locate
            )
        self.assertEqual([call.args[0] for call in pause.call_args_list], list(commons.MAXLAG_WAITS))

    def test_a_popular_line_follows_a_merged_end_station(self) -> None:
        definition = {
            "id": "nishi",
            "operator": "jr-west",
            "name_ja": "西線",
            "sections": [{"line": fixtures.LINE, "from": "Q801551", "to": "Q70"}],
        }
        request = world(fates=[fate("Q70", target=ENTITY_PREFIX + "Q8")])
        with mock.patch.object(popular, "load", return_value=[definition]):
            new = refresh.collect(fixtures.SECTIONS, fixtures.OTHER_STATIONS, request=request, locate=fixtures.locate)
        line = next(line for line in new["lines"] if line["id"] == "nishi-jr-west")
        self.assertEqual([row["station"] for row in line["stations"]], ["Q801551", "Q7", "Q8"])
        self.assertEqual(new["popular_missing"], [])
        self.assertEqual(popular.follow([definition], {})[0]["sections"][0]["to"], "Q70")

    def test_main_keeps_missing_stations(self) -> None:
        new = refresh.collect(
            fixtures.SECTIONS,
            fixtures.OTHER_STATIONS,
            request=world(stations=self.without_nishi()),
            locate=fixtures.locate,
        )
        args = ["--data", str(self.data), "--database", str(self.database), "--report", str(self.root / "r.md")]
        with (
            mock.patch.object(refresh, "collect", return_value=copy.deepcopy(new)),
            mock.patch.object(refresh, "request_json", world(stations=self.without_nishi())),
            mock.patch.object(refresh.mlit, "latest", return_value=("N02-26", b"")),
            mock.patch.object(refresh.n03, "locator", return_value=("N03-2027", fixtures.locate)),
            mock.patch.object(refresh.mlit, "jr_sections", return_value=[]),
            mock.patch.object(refresh.mlit, "other_stations", return_value=[]),
            mock.patch.object(refresh.mlit, "jr_stations", return_value=[]),
            mock.patch("sys.stdout"),
        ):
            self.assertEqual(refresh.main([*args, "--today", "2027-02-01", "--max-loss", "0.5"]), 0)
        self.assertEqual(self.row("Q7"), ("removed", "2027-02-01", None))


class CurrentStatementTests(unittest.TestCase):
    def test_every_statement_query_leaves_out_ended_and_deprecated_statements(self) -> None:
        queries = {
            "operator": wikidata.stations_query("Q1"),
            "adjacency": wikidata_lines.adjacency_query(["Q1"]),
            "codes": wikidata_lines.codes_query(["Q1"]),
            "lines": wikidata_lines.station_lines_query(["Q1"]),
            "labelled": wikidata.labelled_query(["彦根駅"]),
        }
        for name, query in queries.items():
            with self.subTest(name):
                self.assertIn("!= wikibase:DeprecatedRank", query)
                self.assertIn("pq:P582", query)
                self.assertIn("<= NOW()", query)
                self.assertNotIn("wdt:P137 wd:", query)
                self.assertNotIn("wdt:P137 ?", query)
                self.assertNotIn("wdt:P81 ?line", query)

    def test_fates_are_asked_for_in_batches(self) -> None:
        asked: list[str] = []

        def record(url: str, data: dict | None = None) -> dict:
            asked.append((data or {})["query"])
            return {"results": {"bindings": []}}

        with mock.patch.object(history, "STATION_BATCH", 2):
            self.assertEqual(history.fetch_fates({"Q1", "Q2", "Q3"}, set(), record), {})
        self.assertEqual(len(asked), 2)
        self.assertEqual(history.redirects(set(), record), {})
        self.assertEqual(len(asked), 2)

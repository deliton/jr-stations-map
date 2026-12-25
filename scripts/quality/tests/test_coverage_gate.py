import json
import subprocess
import unittest
from unittest import mock

from coverage_gate import evaluate, follow_renames, from_xccov, percent, renamed_paths, uncovered_lines, with_uncovered

RULES = {"minTotalPercent": 80, "minChangedFilePercent": 70, "maxDropPercentPoints": 0}


def data(**files):
    return {"files": {path.replace("__", "/"): {"covered": c, "executable": e} for path, (c, e) in files.items()}}


class PercentTests(unittest.TestCase):
    def test_no_executable_lines_counts_as_covered(self):
        self.assertEqual(percent(0, 0), 100.0)

    def test_rounds_to_two_places(self):
        self.assertEqual(percent(2, 3), 66.67)


class XccovTests(unittest.TestCase):
    def test_reads_only_the_app_target_and_relativizes_paths(self):
        report = {
            "targets": [
                {
                    "name": "AppTests.xctest",
                    "files": [{"path": "/r/AppTests/T.swift", "coveredLines": 1, "executableLines": 1}],
                },
                {"name": "App.app", "files": [{"path": "/r/App/A.swift", "coveredLines": 3, "executableLines": 4}]},
            ]
        }
        result = from_xccov(report, "App.app", "/r")
        self.assertEqual(result["files"], {"App/A.swift": {"covered": 3, "executable": 4}})

    def test_missing_target_fails(self):
        with self.assertRaises(SystemExit):
            from_xccov({"targets": []}, "App.app", "/r")


class RenameTests(unittest.TestCase):
    def test_a_moved_file_is_still_compared_with_its_old_coverage(self):
        renames = renamed_paths("R100\tApp/A.swift\tapps/ios/App/A.swift\n")
        baseline = follow_renames({"files": {"App/A.swift": {"covered": 9, "executable": 10}}}, renames)
        current = {"files": {"apps/ios/App/A.swift": {"covered": 8, "executable": 10}}}
        errors, _ = evaluate(current, baseline, [], RULES)
        self.assertIn("apps/ios/App/A.swift coverage dropped from 90.00% to 80.00%", errors)

    def test_files_that_stayed_keep_their_path(self):
        self.assertEqual(follow_renames(data(App=(1, 1)), {"Other": "New"}), data(App=(1, 1)))


class UncoveredLineTests(unittest.TestCase):
    def run_with(self, stdout: str, returncode: int = 0):
        calls = []

        def run(command, **_):
            calls.append(command)
            return subprocess.CompletedProcess(command, returncode, stdout=stdout, stderr="boom")

        return run, calls

    def test_lists_executable_lines_that_never_ran(self):
        lines = [
            {"line": 3, "isExecutable": True, "executionCount": 0},
            {"line": 1, "isExecutable": True, "executionCount": 2},
            {"line": 2, "isExecutable": False},
            {"line": 5, "isExecutable": True, "executionCount": 4, "subranges": [{"column": 9, "executionCount": 0}]},
            {"line": 6, "isExecutable": True, "executionCount": 4, "subranges": [{"column": 9, "executionCount": 1}]},
        ]
        run, calls = self.run_with(json.dumps({"/r/App/A.swift": lines}))
        self.assertEqual(uncovered_lines("u.xcresult", "/r/App/A.swift", run), [3, 5])
        self.assertEqual(calls[0][-1], "u.xcresult")

    def test_a_failed_lookup_lists_nothing_and_says_why(self):
        run, _ = self.run_with("", returncode=1)
        with mock.patch("builtins.print") as printed:
            self.assertEqual(uncovered_lines("u.xcresult", "/r/App/A.swift", run), [])
        self.assertIn("could not read line coverage of /r/App/A.swift", printed.call_args[0][0])

    def test_lines_keyed_by_another_path_are_still_read(self):
        run, _ = self.run_with(
            json.dumps({"/private/r/App/A.swift": [{"line": 4, "isExecutable": True, "executionCount": 0}]})
        )
        self.assertEqual(uncovered_lines("u.xcresult", "/r/App/A.swift", run), [4])

    def test_only_partly_covered_files_are_looked_up(self):
        run, calls = self.run_with(json.dumps([{"line": 7, "isExecutable": True, "executionCount": 0}]))
        report = {
            "targets": [
                {"name": "App.app", "files": [{"path": "/r/App/A"}, {"path": "/r/App/B"}]},
                {"name": "Other", "files": [{"path": "/r/App/C"}]},
            ]
        }
        current = {"target": "App.app", **data(App__A=(4, 4), App__B=(3, 4))}
        result = with_uncovered(current, report, "/r", "u.xcresult", run)
        self.assertEqual(result["files"]["App/B"]["uncovered"], [7])
        self.assertNotIn("uncovered", result["files"]["App/A"])
        self.assertEqual(calls, [["xcrun", "xccov", "view", "--archive", "--file", "/r/App/B", "--json", "u.xcresult"]])
        _, lines = evaluate(result, None, ["App/B"], RULES)
        self.assertIn("changed App/B: 75.00% (minimum 70%, uncovered lines 7)", lines)


class EvaluateTests(unittest.TestCase):
    def test_passes_when_above_floors_and_no_drop(self):
        errors, _ = evaluate(data(App__A_swift=(9, 10)), data(App__A_swift=(9, 10)), ["App/A_swift"], RULES)
        self.assertEqual(errors, [])

    def test_total_below_floor_fails(self):
        errors, _ = evaluate(data(App__A=(7, 10)), None, [], RULES)
        self.assertIn("total coverage 70.00% is below 80%", errors)

    def test_changed_file_below_floor_fails(self):
        current = data(App__A=(100, 100), App__B=(6, 10))
        errors, _ = evaluate(current, None, ["App/B"], RULES)
        self.assertEqual(errors, ["App/B is 60.00% covered, below 70%"])

    def test_unchanged_file_below_file_floor_is_not_checked(self):
        current = data(App__A=(100, 100), App__B=(6, 10))
        errors, _ = evaluate(current, None, [], RULES)
        self.assertEqual(errors, [])

    def test_drop_against_baseline_fails_even_above_floors(self):
        errors, _ = evaluate(data(App__A=(90, 100)), data(App__A=(95, 100)), [], RULES)
        self.assertIn("total coverage dropped from 95.00% to 90.00%", errors)
        self.assertIn("App/A coverage dropped from 95.00% to 90.00%", errors)

    def test_empty_baseline_only_applies_floors(self):
        errors, lines = evaluate(data(App__A=(9, 10)), {"files": {}}, [], RULES)
        self.assertEqual(errors, [])
        self.assertIn("baseline: base commit has no coverage data", lines)

    def test_empty_report_fails(self):
        errors, _ = evaluate({"files": {}}, None, [], RULES)
        self.assertIn("coverage report has no files for the app target", errors)


if __name__ == "__main__":
    unittest.main()

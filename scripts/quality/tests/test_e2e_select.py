import json
import tempfile
import unittest
from pathlib import Path

from e2e_select import Change, classify, glob_to_regex, parse_changes, select, validate

ROOT = Path(__file__).resolve().parents[3]
MAPPING = {
    "uiTestTarget": "AppUITests",
    "uiTestDir": "AppUITests",
    "uiTestSupport": ["AppUITests/Support/**"],
    "fullSuite": ["App.xcodeproj/**", "App/App.swift", "AppUITests/Support/**"],
    "features": {
        "home": {"sources": ["App/Home/**"], "uiTests": ["HomeUITests"]},
        "map": {"sources": ["App/Map/**", "App/Shared/MapStyle.swift"], "uiTests": ["MapUITests", "PinUITests"]},
    },
    "noUiImpact": ["**/*.md", "docs/**", "AppTests/**"],
}


class GlobTests(unittest.TestCase):
    def test_double_star_matches_root_and_nested(self):
        pattern = glob_to_regex("**/*.md")
        self.assertTrue(pattern.match("README.md"))
        self.assertTrue(pattern.match("docs/a/b.md"))
        self.assertFalse(pattern.match("README.mdx"))

    def test_single_star_stays_in_one_directory(self):
        pattern = glob_to_regex("App/*.swift")
        self.assertTrue(pattern.match("App/A.swift"))
        self.assertFalse(pattern.match("App/Sub/A.swift"))


class SelectTests(unittest.TestCase):
    def run_select(self, *paths, status="M", full=False):
        return select([Change(status, p) for p in paths], MAPPING, force_full=full)

    def test_docs_only_change_runs_no_ui_tests(self):
        result = self.run_select("README.md", "docs/guide.md")
        self.assertEqual(result.mode, "none")
        self.assertEqual(result.only_testing("AppUITests"), [])

    def test_feature_source_runs_that_feature_only(self):
        result = self.run_select("App/Map/MapView.swift")
        self.assertEqual(result.mode, "selected")
        self.assertEqual(result.only_testing("AppUITests"), ["AppUITests/MapUITests", "AppUITests/PinUITests"])

    def test_new_ui_test_runs_itself(self):
        result = self.run_select("AppUITests/SearchUITests.swift", status="A")
        self.assertEqual(result.only_testing("AppUITests"), ["AppUITests/SearchUITests"])

    def test_deleted_ui_test_runs_nothing(self):
        result = self.run_select("AppUITests/OldUITests.swift", status="D")
        self.assertEqual(result.mode, "none")

    def test_deleted_source_still_runs_its_feature(self):
        result = self.run_select("App/Home/Old.swift", status="D")
        self.assertEqual(result.only_testing("AppUITests"), ["AppUITests/HomeUITests"])

    def test_moved_file_runs_the_features_of_both_places(self):
        moved = parse_changes("R100\tApp/Home/Pin.swift\tApp/Map/Pin.swift\n")
        self.assertEqual(select(moved, MAPPING).tests, {"HomeUITests", "MapUITests", "PinUITests"})

    def test_a_folder_that_left_the_map_is_judged_by_its_new_place(self):
        moved = parse_changes("R097\tOld/Map/Pin.swift\tApp/Map/Pin.swift\nD\tOld/Gone.swift\n")
        result = select(moved, MAPPING)
        self.assertEqual(result.tests, {"MapUITests", "PinUITests"})
        self.assertEqual(result.unmapped, ["Old/Gone.swift"])

    def test_a_file_moved_to_an_unmapped_place_is_an_error(self):
        moved = parse_changes("R100\tApp/Map/Pin.swift\tNew/Pin.swift\n")
        self.assertEqual(select(moved, MAPPING).mode, "error")

    def test_a_moved_ui_test_runs_itself(self):
        moved = parse_changes("R100\tOldUITests/MapUITests.swift\tAppUITests/MapUITests.swift\n")
        self.assertEqual(select(moved, MAPPING).tests, {"MapUITests"})

    def test_project_file_forces_full_suite(self):
        result = self.run_select("App/Home/HomeView.swift", "App.xcodeproj/project.pbxproj")
        self.assertEqual(result.mode, "full")
        self.assertEqual(result.only_testing("AppUITests"), [])

    def test_ui_support_change_forces_full_suite(self):
        self.assertEqual(self.run_select("AppUITests/Support/Launch.swift").mode, "full")

    def test_unmapped_file_is_an_error(self):
        result = self.run_select("App/Settings/SettingsView.swift", "README.md")
        self.assertEqual(result.mode, "error")
        self.assertEqual(result.unmapped, ["App/Settings/SettingsView.swift"])

    def test_force_full(self):
        self.assertEqual(self.run_select("README.md", full=True).mode, "full")

    def test_unit_test_changes_need_no_ui_tests(self):
        self.assertEqual(self.run_select("AppTests/HomeTests.swift").mode, "none")

    def test_full_suite_wins_over_feature_order(self):
        self.assertEqual(classify(Change("M", "App/App.swift"), MAPPING)[0], "full")


class ValidateTests(unittest.TestCase):
    def build(self, files: dict[str, str]) -> Path:
        root = Path(tempfile.mkdtemp())
        for path, text in files.items():
            target = root / path
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_text(text)
        return root

    def good_files(self):
        return {
            "App/App.swift": "",
            "App/Home/HomeView.swift": "",
            "App/Map/MapView.swift": "",
            "AppUITests/HomeUITests.swift": "final class HomeUITests: XCTestCase {}",
            "AppUITests/MapUITests.swift": "final class MapUITests: XCTestCase {}",
            "AppUITests/PinUITests.swift": "final class PinUITests: XCTestCase {}",
            "README.md": "",
        }

    def test_valid_tree_has_no_errors(self):
        files = self.good_files()
        self.assertEqual(validate(list(files), MAPPING, self.build(files)), [])

    def test_unmapped_source_file_is_reported(self):
        files = self.good_files() | {"App/Settings/SettingsView.swift": ""}
        errors = validate(list(files), MAPPING, self.build(files))
        self.assertIn("App/Settings/SettingsView.swift is not covered by quality/e2e-map.json", errors)

    def test_ui_test_without_feature_is_reported(self):
        files = self.good_files() | {"AppUITests/LoneUITests.swift": "final class LoneUITests: XCTestCase {}"}
        errors = validate(list(files), MAPPING, self.build(files))
        self.assertIn("AppUITests/LoneUITests.swift is not listed under any feature in quality/e2e-map.json", errors)

    def test_mapped_ui_test_must_exist(self):
        files = self.good_files()
        del files["AppUITests/PinUITests.swift"]
        errors = validate(list(files), MAPPING, self.build(files))
        self.assertIn("UI test PinUITests is mapped but AppUITests/PinUITests.swift does not exist", errors)

    def test_file_name_must_match_class(self):
        files = self.good_files() | {"AppUITests/HomeUITests.swift": "final class Other: XCTestCase {}"}
        errors = validate(list(files), MAPPING, self.build(files))
        self.assertIn("AppUITests/HomeUITests.swift must declare class HomeUITests: XCTestCase", errors)

    def test_feature_with_no_matching_source_is_reported(self):
        files = self.good_files()
        del files["App/Map/MapView.swift"]
        errors = validate(list(files), MAPPING, self.build(files))
        self.assertIn("feature map: no file matches its sources", errors)


class RepositoryMapTests(unittest.TestCase):
    def test_repository_map_is_valid_json_with_required_keys(self):
        mapping = json.loads((ROOT / "quality" / "e2e-map.json").read_text())
        for key in ["uiTestTarget", "uiTestDir", "fullSuite", "features", "noUiImpact"]:
            self.assertIn(key, mapping)


if __name__ == "__main__":
    unittest.main()

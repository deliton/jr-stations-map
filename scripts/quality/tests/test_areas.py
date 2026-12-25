import json
import subprocess
import unittest

from areas import NO_COMMIT, ROOT, RULES, affected, areas_of, changes_between, key, summary
from e2e_select import Change, classify, matches, parse_changes, tracked_files

REAL = json.loads(RULES.read_text(encoding="utf-8"))
MAP = json.loads((ROOT / "quality" / "e2e-map.json").read_text(encoding="utf-8"))
ALL = {"ios", "android", "code", "scripts"}
APPS = ALL - {"scripts"}
BOTH = {"ios", "android", "scripts"}


def names(listing: str) -> set[str]:
    return {name for name, paths in affected(parse_changes(listing), REAL).items() if paths}


class DecisionTests(unittest.TestCase):
    def test_what_each_kind_of_change_affects(self):
        cases = {
            "apps/android/feature/map/src/main/kotlin/net/Map.kt": {"android", "code"},
            "apps/android/gradle/libs.versions.toml": {"android", "code"},
            "apps/ios/JRStationsMap/Screens/Station/StationScreen.swift": {"ios", "code"},
            "apps/ios/.swiftlint.yml": {"ios", "code"},
            "apps/ios/JRStationsMap/Assets.xcassets/Colors/ink.colorset/Contents.json": APPS,
            "apps/ios/JRStationsMap/Resources/Fonts/Inter-Bold.ttf": APPS,
            "apps/ios/JRStationsMap/Localization/Localizable.xcstrings": APPS,
            "database/jr-stations.sqlite": BOTH,
            "data/stations.json": BOTH,
            "fonts/NotoSansJP-Bold.ttf": BOTH,
            "scripts/data/schema.sql": BOTH,
            "scripts/data/wikidata.py": {"scripts"},
            ".github/workflows/quality.yml": ALL,
            ".github/workflows/android.yml": {"android", "scripts"},
            ".github/workflows/snapshots.yml": {"scripts"},
            "scripts/quality/gate.py": {"scripts"},
            "scripts/quality/xcode.sh": {"ios", "scripts"},
            "scripts/quality/pr_meta.py": {"scripts"},
            "scripts/quality/coverage_gate.py": BOTH,
            ".github/workflows/nightly.yml": {"scripts"},
            ".jscpd.json": {"code"},
            "README.md": set(),
            "apps/ios/README.md": set(),
            "docs/location.md": set(),
        }
        for path, expected in cases.items():
            with self.subTest(path=path):
                self.assertEqual(areas_of(path, REAL), expected)

    def test_an_unknown_path_runs_everything(self):
        for path in ("Makefile", "apps/web/index.ts", ".github/actions/setup/action.yml", "JRStationsMap/Old.swift"):
            with self.subTest(path=path):
                self.assertEqual(areas_of(path, REAL), ALL)

    def test_one_file_is_enough_to_wake_an_app(self):
        self.assertEqual(names("M\tapps/android/a.kt\nM\tREADME.md\n"), {"android", "code"})
        self.assertEqual(names("M\tapps/android/a.kt\nM\tapps/ios/JRStationsMap/App/A.swift\n"), APPS)

    def test_a_deleted_file_counts_like_a_changed_one(self):
        self.assertEqual(names("D\tapps/android/a.kt\n"), {"android", "code"})
        self.assertEqual(names("D\tdatabase/jr-stations.sqlite\n"), BOTH)
        self.assertEqual(names("D\tsomething/else.txt\n"), ALL)

    def test_a_file_moved_between_the_apps_wakes_both(self):
        self.assertEqual(names("R100\tapps/ios/JRStationsMap/App/a.json\tapps/android/a.json\n"), APPS)
        self.assertEqual(names("R090\tdocs/a.md\tapps/android/a.kt\n"), {"android", "code"})

    def test_without_a_commit_to_compare_with_everything_runs(self):
        for base in ("", NO_COMMIT, "f" * 40):
            with self.subTest(base=base):
                changes = changes_between(base, "HEAD")
                self.assertIsNone(changes)
                self.assertTrue(all(affected(changes, REAL).values()))

    def test_no_change_affects_nothing(self):
        self.assertEqual(changes_between("HEAD", "HEAD"), [])
        self.assertFalse(any(affected([], REAL).values()))

    def test_the_summary_names_the_files_and_the_skips(self):
        text = summary({"ios": [], "android": [f"{number}.kt" for number in range(7)]})
        self.assertIn("- ios: nothing, its jobs are skipped", text)
        self.assertIn("`4.kt` and 2 more", text)


class RulesTests(unittest.TestCase):
    def test_every_file_with_an_iphone_ui_test_wakes_the_iphone_jobs(self):
        for path in tracked_files():
            if classify(Change("M", path), MAP)[0] in ("full", "test", "feature"):
                self.assertIn("ios", areas_of(path, REAL), path)

    def test_every_tracked_file_is_known(self):
        patterns = REAL["common"] + [pattern for area in REAL["areas"].values() for pattern in area]
        self.assertEqual([path for path in tracked_files() if not matches(path, patterns)], [])

    def test_every_pattern_still_matches_a_file(self):
        files = tracked_files()
        for pattern in {pattern for area in REAL["areas"].values() for pattern in area}:
            self.assertTrue(any(matches(path, [pattern]) for path in files), pattern)


class KeyTests(unittest.TestCase):
    LISTING = "\n".join(
        [
            "100644 blob aaa\tapps/ios/JRStationsMap/App/A.swift",
            "100644 blob bbb\tapps/android/a.kt",
            "100644 blob ccc\tdatabase/jr-stations.sqlite",
            "100644 blob ddd\tREADME.md",
        ]
    )

    def changed(self, old: str, new: str) -> bool:
        return key(self.LISTING, "ios", REAL) != key(self.LISTING.replace(old, new), "ios", REAL)

    def test_only_files_the_iphone_app_depends_on_change_its_key(self):
        self.assertFalse(self.changed("bbb", "eee"))
        self.assertFalse(self.changed("ddd", "eee"))
        self.assertTrue(self.changed("aaa", "eee"))
        self.assertTrue(self.changed("ccc", "eee"))
        self.assertTrue(self.changed("App/A.swift", "App/B.swift"))
        self.assertTrue(self.changed("100644 blob aaa", "100755 blob aaa"))

    def test_the_key_of_a_commit_can_be_read(self):
        script = ROOT / "scripts" / "quality" / "areas.py"
        reply = subprocess.run(["python3", script, "key", "--commit", "HEAD"], capture_output=True, text=True)
        self.assertRegex(reply.stdout, r"^[0-9a-f]{40}\n$")


if __name__ == "__main__":
    unittest.main()

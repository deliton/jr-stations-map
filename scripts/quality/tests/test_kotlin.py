import tempfile
import unittest
import xml.etree.ElementTree as ElementTree
from pathlib import Path

from complexity import command
from kotlin_comments import comment_lines, kotlin_files
from kover_report import coverage, source_paths

REPORT = """
<report name="checked">
  <package name="net/example/data">
    <class name="net/example/data/ClockKt" sourcefilename="Clock.kt"/>
    <sourcefile name="Clock.kt">
      <line nr="3" mi="0" ci="4" mb="0" cb="0"/>
      <line nr="5" mi="2" ci="1" mb="0" cb="0"/>
      <line nr="8" mi="6" ci="0" mb="0" cb="0"/>
    </sourcefile>
  </package>
</report>
"""


def tree(*paths: str) -> Path:
    root = Path(tempfile.mkdtemp())
    for path in paths:
        (root / path).parent.mkdir(parents=True, exist_ok=True)
        (root / path).write_text("")
    return root


class CommentTests(unittest.TestCase):
    def test_finds_every_kind_of_comment(self):
        source = 'val a = 1 // one\n\n/* two\nlines */\n/** three */\nval b = "x"\n'
        self.assertEqual(comment_lines(source), [1, 3, 5])

    def test_leaves_strings_alone(self):
        self.assertEqual(comment_lines('val a = "https://a.b"\nval b = """\n// raw\n"""\n'), [])

    def test_reads_sources_and_build_scripts_but_no_build_output(self):
        root = tree("apps/android/A.kt", "apps/android/b.gradle.kts", "apps/android/c/build/C.kt", "apps/android/d.md")
        names = [path.name for path in kotlin_files(["apps/android"], root)]
        self.assertEqual(names, ["A.kt", "b.gradle.kts"])


class ComplexityTests(unittest.TestCase):
    def test_both_languages_get_the_same_limits(self):
        limits = {"maxCyclomaticComplexity": 10, "maxFunctionLines": 40, "maxParameters": 5}
        config = {"complexity": limits, "swiftSourceDirs": ["ios"], "kotlinSourceDirs": ["android"]}
        swift, kotlin = command(config, "swift"), command(config, "kotlin")
        self.assertEqual(swift[3:-1], kotlin[3:-1])
        self.assertEqual([swift[2], swift[-1], kotlin[2], kotlin[-1]], ["swift", "ios", "kotlin", "android"])


class KoverTests(unittest.TestCase):
    def test_reads_lines_under_the_path_in_the_repository(self):
        root = tree("apps/android/core/data/src/main/kotlin/net/example/data/Clock.kt")
        found = coverage(ElementTree.fromstring(REPORT), source_paths(root / "apps/android", root))
        path = "apps/android/core/data/src/main/kotlin/net/example/data/Clock.kt"
        self.assertEqual(found["files"], {path: {"covered": 2, "executable": 3, "uncovered": [8]}})

    def test_a_file_that_is_not_in_the_repository_fails(self):
        with self.assertRaises(SystemExit):
            coverage(ElementTree.fromstring(REPORT), {})


if __name__ == "__main__":
    unittest.main()

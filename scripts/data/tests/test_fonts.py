import sqlite3
import tempfile
import unittest
from pathlib import Path

import fonts


class FontCharacterTests(unittest.TestCase):
    def test_jis_x_0208_has_kana_kanji_and_full_width_signs(self):
        characters = fonts.jis_x_0208()
        self.assertEqual(len(characters), 6879)
        for character in "あア亜腕熙・ー＝":
            self.assertIn(character, characters)
        self.assertNotIn("A", characters)

    def test_database_text_reads_japanese_and_kana_columns_only(self):
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "test.sqlite"
            with sqlite3.connect(path) as connection:
                connection.execute("CREATE TABLE station (name_ja TEXT, name_kana TEXT, name_en TEXT)")
                connection.execute("INSERT INTO station VALUES ('𩸽駅', 'ほっけえき', 'Zebra')")
                connection.execute("INSERT INTO station VALUES (NULL, NULL, 'Quiet')")
            characters = fonts.database_text(path)
        self.assertEqual(characters, set("𩸽駅ほっけえき"))

    def test_catalog_text_reads_keys_and_values(self):
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "Localizable.xcstrings"
            path.write_text('{"strings": {"駅": {"localizations": {"ja": {"stringUnit": {"value": "鉄"}}}}}}')
            characters = fonts.catalog_text([path])
        self.assertTrue({"駅", "鉄"} <= characters)

    def test_printable_drops_control_characters_and_keeps_ascii(self):
        codepoints = fonts.printable({"\n", "\x7f", "駅"})
        self.assertIn(ord("駅"), codepoints)
        self.assertIn(ord("A"), codepoints)
        self.assertNotIn(ord("\n"), codepoints)
        self.assertNotIn(0x7F, codepoints)

    def test_coverage_ranges_join_neighbouring_code_points(self):
        self.assertEqual(fonts.coverage_ranges({0x41, 0x42, 0x43, 0x3042, 0x3044}), ["0041-0043", "3042", "3044"])


if __name__ == "__main__":
    unittest.main()

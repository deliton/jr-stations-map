import tempfile
import unittest
from pathlib import Path

import captions

MARKER = "\x7f'\"`UNIQ--templatestyles-00000001-QINU`\"'\x7f"


class CaptionTests(unittest.TestCase):
    def test_plain_drops_strip_markers_and_invisible_characters(self):
        self.assertEqual(captions.plain(f"山口線・{MARKER}上山口"), "山口線・上山口")
        self.assertEqual(captions.plain("\u200b仁和寺\u200e本堂\u200d"), "仁和寺本堂")
        self.assertIsNone(captions.plain(f" {MARKER} "))
        self.assertIsNone(captions.plain(None))

    def test_japanese_keeps_captions_the_font_draws(self):
        codepoints = frozenset(map(ord, "五龍城址を東から見る (A)"))
        self.assertEqual(captions.japanese("\u200d五龍城址を東から見る", codepoints), "五龍城址を東から見る")
        self.assertEqual(captions.japanese("五龍城址 (A)\n", codepoints), "五龍城址 (A)")

    def test_japanese_drops_captions_with_characters_the_font_lacks(self):
        codepoints = frozenset(map(ord, "武信神社外明治天皇"))
        self.assertIsNone(captions.japanese("武信神社‗外社", codepoints))
        self.assertIsNone(captions.japanese("明治天皇 메이지천황", codepoints))

    def test_read_coverage_expands_ranges_and_single_code_points(self):
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "coverage.txt"
            path.write_text("0041-0043\n3042\n", encoding="utf-8")
            self.assertEqual(captions.read_coverage(path), frozenset(map(ord, "ABCあ")))

    def test_bundled_coverage_draws_kana_and_kanji_but_not_hangul(self):
        drawable = captions.drawable()
        for character in "あア亜駅 A":
            self.assertIn(ord(character), drawable)
        for character in "메‗ː":
            self.assertNotIn(ord(character), drawable)

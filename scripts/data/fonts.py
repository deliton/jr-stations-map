import argparse
import json
import sqlite3
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "fonts"
TARGET = ROOT / "apps" / "ios" / "JRStationsMap" / "Resources" / "Fonts"
DATABASE = ROOT / "database" / "jr-stations.sqlite"
CATALOGS = sorted((ROOT / "apps" / "ios" / "JRStationsMap" / "Localization").glob("*.xcstrings"))
SWIFT = ROOT / "apps" / "ios" / "JRStationsMap"
SUBSET_FONTS = ("NotoSansJP-Bold.ttf", "NotoSansJP-Medium.ttf")
COVERAGE = SOURCE / "NotoSansJP-coverage.txt"


def jis_x_0208() -> set[str]:
    characters = set()
    for first in range(0xA1, 0xFF):
        for second in range(0xA1, 0xFF):
            try:
                characters.add(bytes([first, second]).decode("euc_jp"))
            except UnicodeDecodeError:
                continue
    return characters


def database_text(path: Path) -> set[str]:
    characters = set()
    with sqlite3.connect(path) as connection:
        tables = [row[0] for row in connection.execute("SELECT name FROM sqlite_master WHERE type = 'table'")]
        for table in tables:
            columns = [row[1] for row in connection.execute(f'PRAGMA table_info("{table}")')]
            for column in [name for name in columns if name.endswith("_ja") or "kana" in name]:
                query = f'SELECT "{column}" FROM "{table}" WHERE "{column}" IS NOT NULL'
                for (value,) in connection.execute(query):
                    characters.update(str(value))
    return characters


def catalog_text(paths: list[Path]) -> set[str]:
    characters = set()
    for path in paths:
        for key, entry in json.loads(path.read_text(encoding="utf-8")).get("strings", {}).items():
            characters.update(key)
            characters.update(json.dumps(entry, ensure_ascii=False))
    return characters


def swift_text(folder: Path) -> set[str]:
    characters = set()
    for path in folder.rglob("*.swift"):
        characters.update(path.read_text(encoding="utf-8"))
    return characters


def printable(characters: set[str]) -> set[int]:
    ascii_range = set(range(0x20, 0x7F))
    return ascii_range | {ord(character) for character in characters if ord(character) >= 0x20 and character != "\x7f"}


def characters(database: Path = DATABASE) -> set[int]:
    return printable(jis_x_0208() | database_text(database) | catalog_text(CATALOGS) | swift_text(SWIFT))


def subset(source: Path, target: Path, codepoints: set[int]) -> int:
    from fontTools import subset as font_subset
    from fontTools.ttLib import TTFont

    options = font_subset.Options()
    options.layout_features = ["*"]
    options.name_IDs = ["*"]
    options.name_languages = ["*"]
    options.notdef_outline = True
    options.glyph_names = False
    font = TTFont(source, recalcTimestamp=False)
    subsetter = font_subset.Subsetter(options)
    subsetter.populate(unicodes=sorted(codepoints))
    subsetter.subset(font)
    font.save(target)
    return target.stat().st_size


def coverage_ranges(codepoints: set[int]) -> list[str]:
    ranges = []
    for codepoint in sorted(codepoints):
        if ranges and ranges[-1][1] == codepoint - 1:
            ranges[-1][1] = codepoint
        else:
            ranges.append([codepoint, codepoint])
    return [f"{first:04X}" if first == last else f"{first:04X}-{last:04X}" for first, last in ranges]


def write_coverage(target: Path = COVERAGE) -> int:
    from fontTools.ttLib import TTFont

    shared = set.intersection(*(set(TTFont(SOURCE / name).getBestCmap()) for name in SUBSET_FONTS))
    target.write_text("\n".join(coverage_ranges(shared)) + "\n", encoding="utf-8")
    return len(shared)


def main() -> int:
    parser = argparse.ArgumentParser(description="Subset Noto Sans JP to the characters the app can show.")
    parser.add_argument("--database", type=Path, default=DATABASE)
    arguments = parser.parse_args()
    print(f"{COVERAGE.name}: {write_coverage()} characters")
    codepoints = characters(arguments.database)
    for name in SUBSET_FONTS:
        size = subset(SOURCE / name, TARGET / name, codepoints)
        print(f"{name}: {(SOURCE / name).stat().st_size} -> {size} bytes, {len(codepoints)} characters")
    return 0


if __name__ == "__main__":
    sys.exit(main())

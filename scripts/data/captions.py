import re
import unicodedata
from functools import cache
from pathlib import Path

COVERAGE = Path(__file__).resolve().parents[2] / "fonts" / "NotoSansJP-coverage.txt"
STRIP_MARKER = re.compile("\x7f'\"`UNIQ--.*?-QINU`\"'\x7f")


def read_coverage(path: Path) -> frozenset[int]:
    codepoints = set()
    for line in path.read_text(encoding="utf-8").split():
        first, _, last = line.partition("-")
        codepoints.update(range(int(first, 16), int(last or first, 16) + 1))
    return frozenset(codepoints)


@cache
def drawable() -> frozenset[int]:
    return read_coverage(COVERAGE)


def plain(text: str | None) -> str | None:
    if text is None:
        return None
    cleaned = "".join(character for character in STRIP_MARKER.sub("", text) if unicodedata.category(character) != "Cf")
    return cleaned.strip() or None


def japanese(text: str | None, codepoints: frozenset[int] | None = None) -> str | None:
    cleaned = plain(text)
    allowed = drawable() if codepoints is None else codepoints
    if cleaned is None or any(ord(character) not in allowed for character in cleaned if ord(character) >= 0x20):
        return None
    return cleaned

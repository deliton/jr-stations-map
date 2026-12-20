import re
from dataclasses import dataclass

import text_dates

HEADING = re.compile(r"^(={2,6})\s*(.+?)\s*\1\s*$")
LEAD = "冒頭"
STATION_SECTIONS = (LEAD, "歴史", "年表", "駅周辺", "概要")
AREA_SECTIONS = ("歴史",)
SKIP_SECTIONS = ("脚注", "注釈", "出典", "参考文献", "関連項目", "外部リンク")
MUNICIPAL = re.compile(
    r"合併|分村|分立|分離|編入|町村制|[市町村]制を?施行|[市町村区](?:が|と|名を|に)?(?:誕生|発足|改称)|新設合併"
)
BLOCK = re.compile(r"^【[^】]*】$")


@dataclass(frozen=True)
class Section:
    path: tuple[str, ...]
    text: str


def split(text: str) -> list[Section]:
    sections: list[Section] = []
    path: list[str] = [LEAD]
    lines: list[str] = []
    for line in text.splitlines():
        match = HEADING.match(line.strip())
        if not match:
            lines.append(line)
            continue
        sections.append(Section(tuple(path), "\n".join(lines).strip()))
        path = [*path[: len(match.group(1)) - 2], match.group(2)] if path != [LEAD] else [match.group(2)]
        lines = []
    sections.append(Section(tuple(path), "\n".join(lines).strip()))
    return [section for section in sections if section.text]


def wanted(section: Section, names: tuple[str, ...]) -> bool:
    if any(name in SKIP_SECTIONS for name in section.path):
        return False
    return any(name in part for part in section.path for name in names)


def select(text: str, names: tuple[str, ...], limit: int) -> list[Section]:
    chosen: list[Section] = []
    used = 0
    for section in split(text):
        if not wanted(section, names):
            continue
        room = limit - used
        if room <= 0:
            break
        chosen.append(Section(section.path, section.text[:room]))
        used += min(len(section.text), room)
    return chosen


def joined(sections: list[Section]) -> str:
    return "\n\n".join(f"【{' / '.join(section.path)}】\n{section.text}" for section in sections)


def municipal(text: str) -> str:
    kept: list[str] = []
    block: str | None = None
    year_line: str | None = None
    for raw in text.splitlines():
        line = raw.strip()
        if BLOCK.match(line):
            block, year_line = line, None
            continue
        parts = text_dates.heading(text_dates.normalize(line))
        dated = parts is not None or (
            year_line is not None and text_dates.MONTH_FIRST.match(text_dates.normalize(line))
        )
        if parts is not None and text_dates.body(parts["rest"]) is None:
            year_line = line
            continue
        if not dated or not MUNICIPAL.search(line):
            continue
        if block:
            kept.append(block)
            block = None
        if parts is None and year_line:
            kept.append(year_line)
            year_line = None
        kept.append(line)
    return "\n".join(kept)

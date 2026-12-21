import re
from dataclasses import dataclass

HEADING = re.compile(r"^(={2,6})\s*(.+?)\s*\1\s*$")
LEAD = "冒頭"
STATION_SECTIONS = (LEAD, "歴史", "年表", "駅周辺", "概要")
AREA_SECTIONS = ("歴史",)
SKIP_SECTIONS = ("脚注", "注釈", "出典", "参考文献", "関連項目", "外部リンク")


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

import json
from collections import defaultdict
from dataclasses import dataclass, field
from pathlib import Path

RULES = Path(__file__).with_name("line_rules.json")
SIGNAL_SUFFIXES = ("信号場", "信号所")


@dataclass(frozen=True)
class Rules:
    aliases: dict[str, str] = field(default_factory=dict)
    ignored: frozenset[str] = frozenset()
    jr_lines: frozenset[str] = frozenset()
    excluded: frozenset[str] = frozenset()
    colors: dict[str, str] = field(default_factory=dict)
    names_en: dict[str, str] = field(default_factory=dict)
    real_gaps: frozenset[str] = frozenset()
    main_only: frozenset[str] = frozenset()
    no_official_color: frozenset[str] = frozenset()
    off_line: dict[str, frozenset[str]] = field(default_factory=dict)
    routes: dict[str, tuple[list[str], list[list[str]]]] = field(default_factory=dict)


def load(path: Path = RULES) -> Rules:
    raw = json.loads(path.read_text(encoding="utf-8"))
    return Rules(
        aliases={item: entry["line"] for item, entry in raw["aliases"].items()},
        ignored=frozenset(raw["ignored"]),
        jr_lines=frozenset(raw["jr_lines"]),
        excluded=frozenset(raw["excluded"]),
        colors={item: entry["color"] for item, entry in raw["colors"].items()},
        names_en={item: entry["name_en"] for item, entry in raw["names_en"].items()},
        real_gaps=frozenset(raw["real_gaps"]),
        main_only=frozenset(raw["main_only"]),
        no_official_color=frozenset(raw["no_official_color"]),
        off_line={line: frozenset(stations) for line, stations in raw["off_line"].items()},
        routes={line: (entry["main"], entry["branches"]) for line, entry in raw["routes"].items()},
    )


def mapped(line: str | None, rules: Rules) -> str | None:
    if line in rules.ignored:
        return None
    return rules.aliases.get(line, line)


def fold(data: dict, rules: Rules) -> dict:
    station_lines = {
        (row["station"], mapped(row["line"], rules))
        for row in data["station_lines"]
        if mapped(row["line"], rules) is not None
    }
    adjacency = [{**row, "line": mapped(row["line"], rules)} for row in data["adjacency"]]
    return {
        **data,
        "station_lines": [{"station": station, "line": line} for station, line in sorted(station_lines)],
        "adjacency": adjacency,
    }


def is_signal(station: dict) -> bool:
    return (station.get("name_ja") or "").endswith(SIGNAL_SUFFIXES)


def contract(pairs: set[frozenset], skipped: set[str]) -> set[frozenset]:
    graph: dict[str, set[str]] = defaultdict(set)
    for pair in pairs:
        a, b = sorted(pair)
        graph[a].add(b)
        graph[b].add(a)
    for node in sorted(skipped & set(graph)):
        neighbours = sorted(graph.pop(node))
        for neighbour in neighbours:
            graph[neighbour].discard(node)
        for index, a in enumerate(neighbours):
            for b in neighbours[index + 1 :]:
                graph[a].add(b)
                graph[b].add(a)
    return {frozenset((a, b)) for a in graph for b in graph[a]}


def keep(line: dict, items: dict[str, dict], rules: Rules) -> bool:
    if line["qid"] in rules.excluded:
        return False
    item = items.get(line["qid"] or "")
    if line["name_kind"] == "popular" or item is None or line["qid"] in rules.jr_lines:
        return True
    return line["operator"] in item["operators"]


def named(line: dict, rules: Rules) -> dict:
    return {**line, "name_en": line["name_en"] or rules.names_en.get(line["qid"] or "")}


def colored(line: dict, rules: Rules) -> dict:
    if line["qid"] in rules.no_official_color:
        return {**line, "color": None}
    color = rules.colors.get(line["qid"] or "") or rules.colors.get(line["id"])
    return {**line, "color": color} if color else line

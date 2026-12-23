import heapq
import json
import math
import re
from collections import defaultdict
from dataclasses import dataclass
from pathlib import Path

from geo import distance_km

DEFINITIONS = Path(__file__).with_name("popular_lines.json")
STOP_NUMBER = re.compile(r"\d{1,3}(?:-\d)?")


@dataclass
class Network:
    graphs: dict[tuple[str, str], dict[str, set[str]]]
    coords: dict[str, tuple[float, float]]
    codes: dict[str, dict]
    items: dict[str, dict]


def load(path: Path = DEFINITIONS) -> list[dict]:
    return json.loads(path.read_text(encoding="utf-8"))


def endpoints(definitions: list[dict]) -> set[str]:
    return {station for definition in definitions for s in definition["sections"] for station in (s["from"], s["to"])}


def follow(definitions: list[dict], moved: dict[str, str]) -> list[dict]:
    return [
        {
            **definition,
            "sections": [
                {**s, "from": moved.get(s["from"], s["from"]), "to": moved.get(s["to"], s["to"])}
                for s in definition["sections"]
            ],
        }
        for definition in definitions
    ]


def trace(previous: dict[str, str | None], end: str) -> list[str]:
    path = [end]
    while previous[path[-1]] is not None:
        path.append(previous[path[-1]])
    return path[::-1]


def shortest(graph: dict[str, set[str]], start: str, end: str, coords: dict) -> list[str] | None:
    best = {start: 0.0}
    previous: dict[str, str | None] = {start: None}
    queue = [(0.0, start)]
    while queue:
        length, node = heapq.heappop(queue)
        if node == end:
            return trace(previous, end)
        if length > best[node]:
            continue
        for neighbour in sorted(graph.get(node, ())):
            step = length + distance_km(coords[node], coords[neighbour])
            if step < best.get(neighbour, math.inf):
                best[neighbour] = step
                previous[neighbour] = node
                heapq.heappush(queue, (step, neighbour))
    return None


def union(network: Network, lines: list[str], operator: str) -> dict[str, set[str]]:
    graph: dict[str, set[str]] = defaultdict(set)
    for line in lines:
        for node, neighbours in network.graphs.get((line, operator), {}).items():
            graph[node] |= neighbours
    return graph


def stops(path: list[str], section: dict, prefix: str | None, codes: dict[str, dict]) -> list[str]:
    if section.get("stops") != "numbered":
        return path
    return [s for s in path if s in (path[0], path[-1]) or number(codes, s, prefix)]


def route(definition: dict, network: Network) -> tuple[list[str], str | None]:
    stations: list[str] = []
    for section in definition["sections"]:
        lines = [section["line"], *section.get("also", [])]
        path = shortest(union(network, lines, definition["operator"]), section["from"], section["to"], network.coords)
        if path is None:
            return [], f"no path from {section['from']} to {section['to']} on {'/'.join(lines)}"
        path = stops(path, section, definition.get("number_prefix"), network.codes)
        stations += path if not stations else path[1:]
    if len(stations) > 1 and stations[0] == stations[-1]:
        stations.pop()
    return stations, None


def number(codes: dict[str, dict], station: str, prefix: str | None) -> str | None:
    if not prefix:
        return None
    numbers = codes.get(station, {}).get("number", [])
    return next((n for n in numbers if n.startswith(prefix) and STOP_NUMBER.fullmatch(n[len(prefix) :])), None)


def record(definition: dict, stations: list[str], network: Network) -> dict:
    qid = definition.get("qid")
    operator = definition["operator"]
    official = [network.items.get(s["line"], {}).get("name_ja") or s["line"] for s in definition["sections"]]
    prefix = definition.get("number_prefix")
    rows = [
        {"station": station, "branch": None, "seq": seq, "code": number(network.codes, station, prefix)}
        for seq, station in enumerate(stations, start=1)
    ]
    sections = [
        {"seq": seq, "line": f"{s['line']}-{operator}", "from": s["from"], "to": s["to"]}
        for seq, s in enumerate(definition["sections"], start=1)
    ]
    return {
        "id": f"{qid or definition['id']}-{operator}",
        "qid": qid,
        "operator": operator,
        "name_ja": definition["name_ja"],
        "name_en": definition.get("name_en"),
        "name_kind": "popular",
        "official_ja": "・".join(dict.fromkeys(official)),
        "kind": "conventional",
        "color": network.items.get(qid, {}).get("color"),
        "sections": sections,
        "stations": rows,
        "links": [],
        "branches": [],
        "loop": definition["sections"][0]["from"] == definition["sections"][-1]["to"],
    }


def apply(lines: list[dict], definitions: list[dict], network: Network) -> tuple[list[dict], list[dict]]:
    built: dict[str, dict] = {}
    missing = []
    for definition in definitions:
        stations, problem = route(definition, network)
        if problem:
            missing.append({"id": definition["id"], "name_ja": definition["name_ja"], "problem": problem})
            continue
        line = record(definition, stations, network)
        built[line["id"]] = line
    kept = [line for line in lines if line["id"] not in built]
    return kept + [built[key] for key in sorted(built)], missing

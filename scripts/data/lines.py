import math
import re
from collections import Counter, defaultdict, deque
from itertools import pairwise

import line_rules
import popular
import service
import stretches
import track
import transfers
from geo import distance_km

TOKYO = (35.681236, 139.767125)
IN_SERVICE = ("open", "suspended")
NUMBER = re.compile(r"^[A-Z]{1,3}(?:-[A-Z]{1,2})?\d{1,3}(?:-\d)?$")
NUMBER_PREFIX = re.compile(r"^[A-Z]{1,3}(?:-[A-Z]{1,2})?")
TELEGRAPH = re.compile(r"^[\u30a1-\u30fa\u30fc]{1,4}$")
SHINKANSEN = "新幹線"
PREFIX_SHARE = 0.1
PREFIX_MINIMUM = 3
DETOUR = 1.25
DETOUR_KM = 1.0
DETOUR_HOPS = 8
SYMBOL_SHARE = 0.5


def classify(code: str) -> tuple[str, str]:
    compact = code.replace(" ", "")
    if NUMBER.match(compact):
        return "number", compact
    if TELEGRAPH.match(code):
        return "telegraph", code
    return "other", code


def station_codes(codes: list[dict]) -> dict[str, dict]:
    result: dict[str, dict] = defaultdict(lambda: {"number": [], "telegraph": [], "other": []})
    for row in codes:
        kind, code = classify(row["code"])
        bucket = result[row["station"]][kind]
        if code not in bucket:
            bucket.append(code)
    return {station: {k: sorted(v) for k, v in parts.items()} for station, parts in result.items()}


def shared_numbers(codes: dict[str, dict], stations: dict[str, dict]) -> dict[str, dict]:
    family: dict[str, set[str]] = defaultdict(set)
    for sid, station in stations.items():
        if station.get("parent_id"):
            family[station["parent_id"]].add(sid)
            family[sid].add(station["parent_id"])
    result = dict(codes)
    for sid, relatives in family.items():
        numbers = set(codes.get(sid, {}).get("number", []))
        numbers |= {n for other in relatives for n in codes.get(other, {}).get("number", [])}
        own = codes.get(sid, {"number": [], "telegraph": [], "other": []})
        result[sid] = {**own, "number": sorted(numbers)}
    return result


def prefix(number: str) -> str:
    found = NUMBER_PREFIX.match(number)
    return found.group(0) if found else number


def edges_by_line(adjacency: list[dict], station_lines: list[dict]) -> dict[str, set[frozenset]]:
    lines_of: dict[str, set[str]] = defaultdict(set)
    for row in station_lines:
        lines_of[row["station"]].add(row["line"])
    edges: dict[str, set[frozenset]] = defaultdict(set)
    for row in adjacency:
        pair = frozenset((row["station"], row["adjacent"]))
        if row["line"]:
            edges[row["line"]].add(pair)
            continue
        shared = lines_of[row["station"]] & lines_of[row["adjacent"]]
        if len(shared) == 1:
            edges[next(iter(shared))].add(pair)
    return edges


def detour(a: str, b: str, graph: dict[str, set[str]], coords: dict[str, tuple[float, float]]) -> float:
    best = {a: 0.0}
    frontier = [(a, 0.0)]
    for _ in range(DETOUR_HOPS):
        following = []
        for node, length in frontier:
            for neighbour in graph[node]:
                if (node, neighbour) in ((a, b), (b, a)):
                    continue
                total = length + distance_km(coords[node], coords[neighbour])
                if total < best.get(neighbour, math.inf):
                    best[neighbour] = total
                    following.append((neighbour, total))
        frontier = following
    return best.get(b, math.inf)


def prune(graph: dict[str, set[str]], coords: dict[str, tuple[float, float]]) -> None:
    edges = sorted(
        {tuple(sorted((a, b))) for a in graph for b in graph[a]}, key=lambda e: -distance_km(coords[e[0]], coords[e[1]])
    )
    for a, b in edges:
        direct = distance_km(coords[a], coords[b])
        if detour(a, b, graph, coords) <= direct * DETOUR + DETOUR_KM:
            graph[a].discard(b)
            graph[b].discard(a)


def bfs(start: str, graph: dict[str, set[str]]) -> dict[str, str | None]:
    parents: dict[str, str | None] = {start: None}
    queue = deque([start])
    while queue:
        node = queue.popleft()
        for neighbour in sorted(graph[node]):
            if neighbour not in parents:
                parents[neighbour] = node
                queue.append(neighbour)
    return parents


def farthest(start: str, graph: dict[str, set[str]]) -> tuple[str, dict[str, str | None]]:
    parents = bfs(start, graph)
    depth: dict[str, int] = {}
    for node in parents:
        parent = parents[node]
        depth[node] = 0 if parent is None else depth[parent] + 1
    end = max(sorted(parents), key=lambda node: depth[node])
    return end, parents


def walk(end: str, parents: dict[str, str | None]) -> list[str]:
    path = [end]
    while parents[path[-1]] is not None:
        path.append(parents[path[-1]])
    return path


def loop(nodes: set[str], graph: dict[str, set[str]], start: str) -> list[str]:
    path = [start]
    previous = None
    while len(path) < len(nodes):
        options = sorted(n for n in graph[path[-1]] if n != previous and n not in path)
        previous = path[-1]
        path.append(options[0])
    return path


def main_path(nodes: set[str], graph: dict[str, set[str]], near: str) -> list[str]:
    if len(nodes) > 2 and all(len(graph[n]) == 2 for n in nodes):
        return loop(nodes, graph, near)
    first, _ = farthest(min(nodes), graph)
    last, parents = farthest(first, graph)
    return walk(last, parents)


def branches(path: list[str], nodes: set[str], graph: dict[str, set[str]]) -> list[tuple[str, str]]:
    position = {node: index for index, node in enumerate(path)}
    seen = set(path)
    queue = deque((node, node, 0) for node in path)
    found: list[tuple[int, int, str, str]] = []
    while queue:
        node, junction, depth = queue.popleft()
        for neighbour in sorted(graph[node] - seen):
            seen.add(neighbour)
            found.append((position[junction], depth + 1, neighbour, junction))
            queue.append((neighbour, junction, depth + 1))
    return [(station, junction) for _, _, station, junction in sorted(found)]


def components(graph: dict[str, set[str]]) -> list[set[str]]:
    left = set(graph)
    parts = []
    while left:
        part = set(bfs(min(left), graph))
        parts.append(part)
        left -= part
    return sorted(parts, key=lambda part: (-len(part), min(part)))


def graph_of(pairs: set[frozenset], coords: dict[str, tuple[float, float]]) -> dict[str, set[str]]:
    graph: dict[str, set[str]] = defaultdict(set)
    for pair in pairs:
        a, b = sorted(pair)
        graph[a].add(b)
        graph[b].add(a)
    prune(graph, coords)
    return graph


def order(pairs: set[frozenset], coords: dict[str, tuple[float, float]]) -> list[dict]:
    return order_graph(graph_of(pairs, coords), coords)


def order_graph(graph: dict[str, set[str]], coords: dict[str, tuple[float, float]]) -> list[dict]:
    rows: list[dict] = []
    for index, part in enumerate(components(graph)):
        near = min(sorted(part), key=lambda n: distance_km(coords[n], TOKYO))
        path = main_path(part, graph, near)
        if distance_km(coords[path[-1]], TOKYO) < distance_km(coords[path[0]], TOKYO):
            path.reverse()
        label = None if index == 0 else f"part-{index + 1}"
        rows += [{"station": node, "branch": label} for node in path]
        rows += [{"station": node, "branch": label or junction} for node, junction in branches(path, part, graph)]
    return [{**row, "seq": seq} for seq, row in enumerate(rows, start=1)]


def held(rows: list[dict]) -> set[frozenset]:
    groups: dict[str | None, list[str]] = defaultdict(list)
    for row in rows:
        groups[row["branch"]].append(row["station"])
    junctions = [key for key in groups if key and not key.startswith("part-")]
    inside = {frozenset(pair) for chain in groups.values() for pair in pairwise(chain)}
    return inside | {frozenset((key, groups[key][0])) for key in junctions}


def links(rows: list[dict], graph: dict[str, set[str]], loop: bool = False) -> list[list[str]]:
    pairs = {frozenset((a, b)) for a, neighbours in graph.items() for b in neighbours} - held(rows)
    if loop:
        main = [row["station"] for row in rows if row["branch"] is None]
        pairs.discard(frozenset((main[0], main[-1])))
    return sorted(sorted(pair) for pair in pairs)


def longest_run(numbers: list[list[str]], wanted: str) -> int:
    best = run = 0
    for station in numbers:
        run = run + 1 if any(prefix(n) == wanted for n in station) else 0
        best = max(best, run)
    return best


def line_prefixes(numbers: list[list[str]]) -> dict[str, int]:
    counts = Counter(prefix(n) for station in numbers for n in set(station))
    needed = max(PREFIX_MINIMUM, PREFIX_SHARE * len(numbers))
    return {
        p: count
        for p, count in counts.items()
        if count >= needed or (count >= PREFIX_MINIMUM and longest_run(numbers, p) >= PREFIX_MINIMUM)
    }


def numbers_for(rows: list[dict], codes: dict[str, dict], shinkansen: bool = False) -> None:
    numbers = [codes.get(row["station"], {}).get("number", []) for row in rows]
    prefixes = {} if shinkansen else line_prefixes(numbers)
    for row, station_numbers in zip(rows, numbers, strict=True):
        matches = sorted((n for n in station_numbers if prefix(n) in prefixes), key=lambda n: -prefixes[prefix(n)])
        row["code"] = matches[0] if matches else None


def jr_codes(codes: list[dict], operators: list[dict]) -> list[dict]:
    jr = {operator["qid"] for operator in operators}
    return [row for row in codes if not (jr and row.get("operator") and row["operator"] not in jr)]


def by_operator(pairs: set[frozenset], station_ops: dict[str, list[str]]) -> dict[str, set[frozenset]]:
    result: dict[str, set[frozenset]] = defaultdict(set)
    for pair in pairs:
        a, b = sorted(pair)
        for operator in set(station_ops[a]) & set(station_ops[b]):
            result[operator].add(pair)
    return result


def kind(item: dict) -> str:
    return "shinkansen" if SHINKANSEN in (item.get("name_ja") or "") else "conventional"


def combined_edges(
    data: dict, usable: set[str], sections: list, features: list
) -> dict[tuple[str, str], set[frozenset]]:
    stations = {s["id"]: s for s in data["stations"]}
    items = {item["id"]: item for item in data["line_items"]}
    station_ops = {sid: s["operators"] for sid, s in stations.items()}
    known = {
        (line, operator): pairs
        for line, all_pairs in edges_by_line(data["adjacency"], data["station_lines"]).items()
        for operator, pairs in by_operator({pair for pair in all_pairs if pair <= usable}, station_ops).items()
    }
    combined: dict[tuple[str, str], set[frozenset]] = defaultdict(set)
    for key, pairs in known.items():
        combined[key] |= pairs
    for key, pairs in track.edges(stations, usable, items, known, list(sections), list(features)).items():
        combined[key] |= pairs
    return combined


def main_piece(graph: dict[str, set[str]]) -> dict[str, set[str]]:
    nodes = components(graph)[0]
    return {node: graph[node] & nodes for node in nodes}


def own_items(route: stretches.Route, graph: dict[str, set[str]], stations: dict[str, dict]) -> stretches.Route:
    parent_of = {sid: s["parent_id"] for sid, s in stations.items() if s["parent_id"]}
    items = {root(node, parent_of): node for node in graph} | {node: node for node in graph}
    main, sides = route
    return [items[s] for s in main if s in items], [[items[s] for s in side if s in items] for side in sides]


def laid_out(line_id: str, graph: dict[str, set[str]], stations: dict[str, dict], rules) -> stretches.Layout:
    coords = {sid: (stations[sid]["lat"], stations[sid]["lon"]) for sid in graph}
    if line_id in rules.routes:
        return stretches.along(own_items(rules.routes[line_id], graph, stations), graph, coords)
    rows = order_graph(graph, coords)
    main = [row["station"] for row in rows if row["branch"] is None]
    loop = len(main) > 2 and main[-1] in graph[main[0]]
    return stretches.Layout(rows, stretches.junctions(rows), links(rows, graph, loop), loop)


def official(item: dict, operator: str, layout: stretches.Layout, codes: dict[str, dict]) -> dict:
    line = line_record(item, operator, layout.rows, codes)
    return {**line, "loop": layout.loop, "links": layout.links, "branches": layout.branches}


def derive(
    data: dict,
    definitions: list[dict] = (),
    sections: list[dict] = (),
    features: list[dict] = (),
    rules: line_rules.Rules | None = None,
) -> tuple[list[dict], list[dict]]:
    rules = rules or line_rules.Rules()
    data = line_rules.fold(data, rules)
    stations = {s["id"]: s for s in data["stations"]}
    coords = {sid: (s["lat"], s["lon"]) for sid, s in stations.items()}
    codes = shared_numbers(station_codes(jr_codes(data["codes"], data.get("operators", []))), stations)
    usable = {sid for sid, s in stations.items() if s["lat"] is not None and s["status"] in IN_SERVICE}
    items = {item["id"]: item for item in data["line_items"]}
    combined = combined_edges(data, usable, sections, features)
    signals = {sid for sid, s in stations.items() if line_rules.is_signal(s) or not service.is_passenger(s)}
    parent_of = {sid: s["parent_id"] for sid, s in stations.items() if s["parent_id"]}
    graphs = {}
    for key in sorted(combined, key=lambda key: (int(key[0][1:]), key[1])):
        passed = rules.off_line.get(key[0], frozenset())
        passed = {sid for pair in combined[key] for sid in pair if passed & {sid, root(sid, parent_of)}}
        pairs = line_rules.contract(combined[key], signals | passed)
        if pairs:
            graphs[key] = graph_of(pairs, coords)
    lines = []
    for (line_id, operator), graph in graphs.items():
        if line_id in rules.main_only:
            graph = main_piece(graph)
        if line_id in items:
            layout = laid_out(f"{line_id}-{operator}", graph, stations, rules)
            lines.append(official(items[line_id], operator, layout, codes))
    lines, missing = popular.apply(lines, definitions, popular.Network(graphs, coords, codes, items))
    lines = [
        line_rules.colored(line_rules.named(line, rules), rules)
        for line in lines
        if line_rules.keep(line, items, rules)
    ]
    lines = covered(with_symbols(under_parents(lines, stations, usable)))
    return with_towards(lines, stations), missing


def symbol(line: dict) -> str | None:
    main = [row["code"] for row in line["stations"] if row["branch"] is None]
    prefixes = Counter(prefix(code) for code in main if code)
    if len(prefixes) != 1 or sum(prefixes.values()) < SYMBOL_SHARE * len(main):
        return None
    return next(iter(prefixes)).removeprefix("JR-")


def with_symbols(lines: list[dict]) -> list[dict]:
    return [{**line, "symbol": symbol(line)} for line in lines]


def span(order: list[str], start: str, end: str) -> list[str]:
    first, last = order.index(start), order.index(end)
    if last < first and end == order[0]:
        return order[first:] + [end]
    return order[min(first, last) : max(first, last) + 1]


def section_stops(line: dict) -> dict[str, set[str]]:
    order = [row["station"] for row in line["stations"]]
    stops: dict[str, set[str]] = defaultdict(set)
    for section in line["sections"]:
        if section["from"] in order and section["to"] in order:
            stops[section["line"]] |= set(span(order, section["from"], section["to"]))
    return stops


def covered(lines: list[dict]) -> list[dict]:
    cover: dict[tuple[str, str], str] = {}
    for line in sorted(lines, key=lambda line: line["id"], reverse=True):
        for official, stations in section_stops(line).items():
            cover |= {(official, station): line["id"] for station in stations}
    return [
        {
            **line,
            "stations": [{**row, "covered_by": covering(line, row["station"], cover)} for row in line["stations"]],
        }
        for line in lines
    ]


def covering(line: dict, station: str, cover: dict[tuple[str, str], str]) -> str | None:
    if line["name_kind"] == "popular":
        return None
    return cover.get((line["id"], station))


def end_names(station: dict) -> dict[str, str | None]:
    return {
        "ja": transfers.base_name(station["name_ja"]) or None,
        "en": transfers.base_name_en(station["name_en"]) or None,
    }


def with_towards(lines: list[dict], stations: dict[str, dict]) -> list[dict]:
    result = []
    for line in lines:
        main = [row["station"] for row in line["stations"] if row["branch"] is None]
        ends = {"toward_start_ja": None, "toward_start_en": None, "toward_end_ja": None, "toward_end_en": None}
        if main and not line["loop"]:
            first, last = end_names(stations[main[0]]), end_names(stations[main[-1]])
            ends = {
                "toward_start_ja": first["ja"],
                "toward_start_en": first["en"],
                "toward_end_ja": last["ja"],
                "toward_end_en": last["en"],
            }
        result.append({**line, **ends})
    return result


def root(station: str, parent_of: dict[str, str]) -> str:
    seen = {station}
    while parent_of.get(station) and parent_of[station] not in seen:
        station = parent_of[station]
        seen.add(station)
    return station


def under_parents(lines: list[dict], stations: dict[str, dict], usable: set[str]) -> list[dict]:
    parent_of = {sid: s["parent_id"] for sid, s in stations.items() if s["parent_id"] in usable and sid in usable}
    tops = {sid: root(sid, parent_of) for sid in parent_of}
    return [{**line, **moved(line, tops)} for line in lines]


def moved(line: dict, parent_of: dict[str, str]) -> dict:
    rows = []
    seen = set()
    for row in line["stations"]:
        station = parent_of.get(row["station"], row["station"])
        if station in seen:
            continue
        seen.add(station)
        branch = parent_of.get(row["branch"], row["branch"])
        rows.append({**row, "station": station, "branch": branch, "seq": len(rows) + 1})
    sections = [
        {
            **section,
            "from": parent_of.get(section["from"], section["from"]),
            "to": parent_of.get(section["to"], section["to"]),
        }
        for section in line["sections"]
    ]
    pairs = [sorted(parent_of.get(station, station) for station in pair) for pair in line.get("links", ())]
    branches = moved_branches(line, rows, parent_of)
    return {"stations": rows, "sections": sections, "links": pairs, "branches": branches}


def moved_branches(line: dict, rows: list[dict], parent_of: dict[str, str]) -> list[dict]:
    used = {row["branch"] for row in rows}
    found = [{key: parent_of.get(value, value) for key, value in one.items()} for one in line.get("branches", ())]
    return [branch for branch in found if branch["id"] in used]


def line_record(item: dict, operator: str, ordered: list[dict], codes: dict[str, dict]) -> dict:
    numbers_for(ordered, codes, kind(item) == "shinkansen")
    name_ja = item["name_ja"] or item["id"]
    return {
        "id": f"{item['id']}-{operator}",
        "qid": item["id"],
        "operator": operator,
        "name_ja": name_ja,
        "name_en": item["name_en"],
        "name_kind": "official",
        "official_ja": name_ja,
        "kind": kind(item),
        "color": item["color"],
        "sections": [],
        "stations": ordered,
    }


def pieces(line: dict) -> int:
    return len(
        {row["branch"] for row in line["stations"] if row["branch"] is None or row["branch"].startswith("part-")}
    )


def with_codes(stations: list[dict], codes: list[dict]) -> list[dict]:
    by_station = station_codes(codes)
    result = []
    for station in stations:
        parts = by_station.get(station["id"], {"number": [], "telegraph": [], "other": []})
        result.append(
            {
                **station,
                "station_numbers": parts["number"],
                "telegraph_code": parts["telegraph"][0] if parts["telegraph"] else None,
                "other_codes": parts["other"] + parts["telegraph"][1:],
            }
        )
    return result

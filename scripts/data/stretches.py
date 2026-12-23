from collections import deque
from dataclasses import dataclass, field
from itertools import pairwise

from geo import distance_km

Route = tuple[list[str], list[list[str]]]
JOIN_KM = 20.0


class RouteError(RuntimeError):
    pass


@dataclass
class Layout:
    rows: list[dict]
    branches: list[dict]
    links: list[list[str]] = field(default_factory=list)
    loop: bool = False


def junctions(rows: list[dict]) -> list[dict]:
    keys = dict.fromkeys(row["branch"] for row in rows)
    return [{"id": key, "from": key, "to": None} for key in keys if key and not key.startswith("part-")]


def shortest(start: str, end: str, graph: dict[str, set[str]], closed: set[str]) -> list[str] | None:
    parents: dict[str, str | None] = {start: None}
    queue = deque([start])
    while queue and end not in parents:
        node = queue.popleft()
        for neighbour in sorted(graph.get(node, set()) - closed - set(parents)):
            parents[neighbour] = node
            queue.append(neighbour)
    if end not in parents:
        return None
    path = [end]
    while parents[path[-1]] is not None:
        path.append(parents[path[-1]])
    return path[::-1]


def joined(start: str, end: str, coords: dict) -> list[str]:
    if distance_km(coords[start], coords[end]) > JOIN_KM:
        raise RouteError(f"no way from {start} to {end}")
    return [start, end]


def chain(stops: list[str], graph: dict[str, set[str]], closed: set[str], coords: dict) -> list[str]:
    path = stops[:1]
    for start, end in pairwise(stops):
        others = (closed | set(path) | set(stops)) - {start, end}
        path += (shortest(start, end, graph, others) or joined(start, end, coords))[1:]
    return path


def nearest(station: str, placed: list[str], coords: dict) -> str:
    return min(placed, key=lambda other: (distance_km(coords[station], coords[other]), other), default=station)


def strays(rows: list[dict], graph: dict[str, set[str]], coords: dict) -> list[tuple[str, str]]:
    main = [row["station"] for row in rows if row["branch"] is None]
    left = set(graph) - {row["station"] for row in rows}
    return [(station, nearest(station, main, coords)) for station in sorted(left)]


def stations_of(layout: Layout) -> set[str]:
    return {row["station"] for row in layout.rows}


def key_of(layout: Layout, junction: str) -> str:
    taken = any(one["from"] == junction for one in layout.branches)
    return f"{junction}-{len(layout.branches) + 1}" if taken else junction


def leave(layout: Layout, side: list[str], graph: dict[str, set[str]], coords: dict) -> None:
    placed = stations_of(layout)
    path = chain(side, graph, placed - {side[0], side[-1]}, coords)
    end = path[-1] if path[-1] in placed else None
    own = path[1:-1] if end else path[1:]
    key = key_of(layout, path[0])
    layout.branches.append({"id": key, "from": path[0], "to": end})
    layout.rows += [{"station": station, "branch": key} for station in own]
    if end:
        layout.links.append(sorted((path[-2], end)))


def hang(layout: Layout, station: str, junction: str) -> None:
    if junction not in {one["id"] for one in layout.branches}:
        layout.branches.append({"id": junction, "from": junction, "to": None})
    layout.rows.append({"station": station, "branch": junction})


def along(route: Route, graph: dict[str, set[str]], coords: dict) -> Layout:
    stops, sides = route[0], [side for side in route[1] if len(side) > 1]
    aside = {station for side in sides for station in side[1:-1]} - set(stops)
    layout = Layout([{"station": station, "branch": None} for station in chain(stops, graph, aside, coords)], [])
    for side in sides:
        leave(layout, side, graph, coords)
    for station, junction in strays(layout.rows, graph, coords):
        hang(layout, station, junction)
    layout.rows = [{**row, "seq": seq} for seq, row in enumerate(layout.rows, start=1)]
    return layout

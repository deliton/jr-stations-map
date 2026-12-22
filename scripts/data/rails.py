import math
from collections import defaultdict
from dataclasses import dataclass, field

import shapes
import transfers
from geo import distance_km

GAP_KM = 0.11
DETOUR = 3.0
TOUCH_M = 60.0
CELL = 0.0015

Point = tuple[float, float]
Node = tuple[bool, Point]
Name = tuple[str, str]


@dataclass(frozen=True)
class Edge:
    points: tuple[Point, ...]
    shinkansen: bool
    names: frozenset[Name]
    km: float

    @property
    def ends(self) -> tuple[Node, Node]:
        return (self.shinkansen, self.points[0]), (self.shinkansen, self.points[-1])


@dataclass(frozen=True)
class Platform:
    operator: str
    line: str
    shinkansen: bool
    points: tuple[Point, ...]
    middle: Point

    @property
    def node(self) -> Node:
        return self.shinkansen, self.middle

    @property
    def name(self) -> Name:
        return self.operator, self.line


@dataclass
class Rails:
    edges: list[Edge] = field(default_factory=list)
    graph: dict[Node, list[tuple[int, Node]]] = field(default_factory=lambda: defaultdict(list))
    platforms: dict[str, list[Platform]] = field(default_factory=lambda: defaultdict(list))
    at: dict[Node, Platform] = field(default_factory=dict)

    def add(self, points: list[Point], shinkansen: bool, names: frozenset[Name]) -> None:
        edge = Edge(tuple(points), shinkansen, names, shapes.length_km(points))
        start, end = edge.ends
        if start != end or len(points) > 2:
            self.graph[start].append((len(self.edges), end))
            self.graph[end].append((len(self.edges), start))
            self.edges.append(edge)


def metres(a: Point, b: Point) -> float:
    return distance_km((a[1], a[0]), (b[1], b[0])) * 1000


def cut(points: list[Point], at_km: float) -> tuple[list[Point], list[Point]]:
    walked = 0.0
    for index, (a, b) in enumerate(zip(points, points[1:], strict=False)):
        length = metres(a, b) / 1000
        if walked + length >= at_km and length:
            t = (at_km - walked) / length
            point = round(a[0] + t * (b[0] - a[0]), 6), round(a[1] + t * (b[1] - a[1]), 6)
            return [*points[: index + 1], point], [point, *points[index + 1 :]]
        walked += length
    return list(points), [points[-1]]


def unique(sections: list[dict]) -> dict[tuple[bool, frozenset], tuple[list[Point], set[Name]]]:
    found: dict[tuple[bool, frozenset], tuple[list[Point], set[Name]]] = {}
    for section in sections:
        key = section["shinkansen"], frozenset(section["points"])
        _, names = found.setdefault(key, (section["points"], set()))
        names.add((section["operator"], shapes.normalized(section["name"])))
    return found


def build(sections: list[dict], stations: list[dict]) -> Rails:
    rails = Rails()
    stops: dict[tuple[bool, frozenset], list[dict]] = defaultdict(list)
    for station in stations:
        if station.get("track"):
            stops[(station["shinkansen"], frozenset(station["track"]))].append(station)
    for key, (points, names) in unique(sections).items():
        if key not in stops:
            rails.add(points, key[0], frozenset(names))
            continue
        halves = cut(points, shapes.length_km(points) / 2)
        for half in halves:
            rails.add(half, key[0], frozenset(names))
        for station in stops[key]:
            add_platform(rails, station, points, halves[1][0])
    for start, end, names in gaps(rails):
        rails.add([start[1], end[1]], start[0], names)
    return rails


def add_platform(rails: Rails, station: dict, points: list[Point], middle: Point) -> None:
    line = shapes.normalized(station["line"])
    platform = Platform(station["operator"], line, station["shinkansen"], tuple(points), middle)
    rails.platforms[transfers.match_name(station["name"])].append(platform)
    rails.at[platform.node] = platform


def cell(node: Node) -> tuple[bool, int, int]:
    return node[0], math.floor(node[1][0] / CELL), math.floor(node[1][1] / CELL)


def gaps(rails: Rails) -> list[tuple[Node, Node, frozenset[Name]]]:
    cells: dict[tuple[bool, int, int], list[Node]] = defaultdict(list)
    for node in rails.graph:
        cells[cell(node)].append(node)
    found = {}
    for node, neighbours in list(rails.graph.items()):
        if len(neighbours) != 1:
            continue
        edge = rails.edges[neighbours[0][0]]
        reached = within(rails, node, GAP_KM * DETOUR)
        away = edge.points[-2] if edge.ends[1] == node else edge.points[1]
        near = [
            other
            for other in around(node, cells)
            if reached.get(other, math.inf) * 1000 > DETOUR * metres(node[1], other[1])
            and onward(away, node[1], other[1])
        ]
        other = min(near, key=lambda other: metres(node[1], other[1]), default=None)
        if other and metres(node[1], other[1]) <= GAP_KM * 1000:
            found[frozenset((node, other))] = (node, other, edge.names)
    return list(found.values())


def onward(before: Point, end: Point, after: Point) -> bool:
    if metres(end, after) <= TOUCH_M:
        return True
    scale = math.cos(math.radians(end[1]))
    came = (end[0] - before[0]) * scale, end[1] - before[1]
    goes = (after[0] - end[0]) * scale, after[1] - end[1]
    return came[0] * goes[0] + came[1] * goes[1] > 0


def within(rails: Rails, start: Node, reach_km: float) -> dict[Node, float]:
    reached = {start: 0.0}
    queue = [start]
    while queue:
        node = queue.pop()
        for index, neighbour in rails.graph[node]:
            total = reached[node] + rails.edges[index].km
            if total <= reach_km and total < reached.get(neighbour, math.inf):
                reached[neighbour] = total
                queue.append(neighbour)
    return reached


def around(node: Node, cells: dict[tuple[bool, int, int], list[Node]]) -> list[Node]:
    kind, x, y = cell(node)
    return [n for dx in (-1, 0, 1) for dy in (-1, 0, 1) for n in cells.get((kind, x + dx, y + dy), [])]

import heapq
import itertools
from collections import defaultdict
from dataclasses import dataclass, field

import shapes
import transfers
from geo import distance_km
from rails import Node, Platform, Rails

STATION_KM = 0.6
SWITCH_KM = 0.4
OTHER_TRACK = 1.6
CLOSED = 100.0
DETOUR = 4.0
DETOUR_KM = 5.0
BRANCH_KM = 35.0
TAIL_KM = 1.0
BESIDE_KM = 0.2


@dataclass
class Leg:
    found: dict[Node, tuple[float, Node, list[int]]]
    changed: dict[Node, Node] = field(default_factory=dict)


@dataclass
class Route:
    edges: set[int] = field(default_factory=set)
    stops: dict[str, set[Node]] = field(default_factory=lambda: defaultdict(set))
    breaks: list[tuple[str, str]] = field(default_factory=list)
    unreached: list[tuple[str, str]] = field(default_factory=list)


@dataclass(frozen=True)
class Finder:
    rails: Rails
    stations: dict[str, dict]
    names: frozenset
    shinkansen: bool

    def point(self, station: str) -> tuple[float, float]:
        return self.stations[station]["lat"], self.stations[station]["lon"]

    def platforms(self, station: str) -> list[Node]:
        named = self.rails.platforms.get(transfers.match_name(self.stations[station]["name_ja"]), [])
        near = [p for p in named if p.shinkansen == self.shinkansen and self.close(p, station)]
        own = [p for p in near if p.name in self.names]
        return sorted({p.node for p in own or near})

    def close(self, platform: Platform, station: str) -> bool:
        lon, lat = platform.middle
        return distance_km(self.point(station), (lat, lon)) <= STATION_KM

    def flood(self, starts: dict[Node, float], goals: list[Node], cap: float, other: float = OTHER_TRACK) -> dict:
        costs = dict(starts)
        previous: dict[Node, tuple[int, Node]] = {}
        heap = [(cost, node) for node, cost in starts.items()]
        heapq.heapify(heap)
        limit = min(costs.values()) + cap
        done: set[Node] = set()
        left = set(goals)
        while heap and left:
            cost, node = heapq.heappop(heap)
            if cost > limit:
                break
            if node in done:
                continue
            done.add(node)
            left.discard(node)
            for index, neighbour in self.rails.graph[node]:
                edge = self.rails.edges[index]
                total = cost + edge.km * (1.0 if edge.names & self.names else other)
                if total < costs.get(neighbour, float("inf")):
                    costs[neighbour] = total
                    previous[neighbour] = (index, node)
                    heapq.heappush(heap, (total, neighbour))
        return {goal: (costs[goal], *walked(goal, previous)) for goal in goals if goal in done}


def walked(goal: Node, previous: dict[Node, tuple[int, Node]]) -> tuple[Node, list[int]]:
    path = []
    node = goal
    while node in previous:
        index, node = previous[node]
        path.append(index)
    return node, path[::-1]


def names_of(line: dict, lines: dict[str, dict]) -> frozenset:
    official = [line, *(lines[section["line"]] for section in line["sections"] if section["line"] in lines)]
    return frozenset((one["operator"], shapes.normalized(one["name_ja"])) for one in official)


def follow(chain: list[str], finder: Finder, route: Route) -> None:
    legs: list[tuple[str, str, Leg]] = []
    for a, b in itertools.pairwise([station for station in chain if finder.platforms(station)]):
        starts, changed = entries(finder.platforms(a), legs[-1][2] if legs else None)
        cap = distance_km(finder.point(a), finder.point(b)) * DETOUR + DETOUR_KM
        found = finder.flood(starts, finder.platforms(b), cap)
        if found:
            legs.append((a, b, Leg(found, changed)))
            continue
        route.breaks.append((a, b))
        retrace(legs, route)
        legs = []
    retrace(legs, route)


def entries(platforms: list[Node], leg: Leg | None) -> tuple[dict[Node, float], dict[Node, Node]]:
    if leg is None:
        return dict.fromkeys(platforms, 0.0), {}
    costs = {node: found[0] for node, found in leg.found.items()}
    best = min(costs, key=lambda node: (costs[node], node))
    switched = costs[best] + SWITCH_KM
    changed = {node: best for node in platforms if switched < costs.get(node, float("inf"))}
    return {node: min(costs.get(node, switched), switched) for node in platforms}, changed


def retrace(legs: list[tuple[str, str, Leg]], route: Route) -> None:
    if not legs:
        return
    last = legs[-1][2].found
    node = min(last, key=lambda goal: (last[goal][0], goal))
    changed: dict[Node, Node] = {}
    for a, b, leg in reversed(legs):
        node = changed.get(node, node)
        route.stops[b].add(node)
        _, node, path = leg.found[node]
        route.stops[a].add(node)
        route.edges.update(path)
        changed = leg.changed


def attach(station: str, junction: str, finder: Finder, route: Route) -> None:
    starts = {node: 0.0 for index in route.edges for node in finder.rails.edges[index].ends}
    goals = finder.platforms(station)
    if not starts or not goals:
        return
    found = finder.flood(starts, goals, BRANCH_KM, CLOSED)
    if not found:
        route.unreached.append((junction, station))
        return
    node = min(found, key=lambda goal: (found[goal][0], goal))
    route.stops[station].add(node)
    route.edges.update(found[node][2])


def connect(line: dict, finder: Finder, route: Route) -> None:
    for a, b in line.get("links", ()):
        starts, goals = finder.platforms(a), finder.platforms(b)
        if not starts or not goals:
            continue
        cap = distance_km(finder.point(a), finder.point(b)) + DETOUR_KM
        found = finder.flood(dict.fromkeys(starts, 0.0), goals, cap)
        if not found:
            route.unreached.append((a, b))
            continue
        node = min(found, key=lambda goal: (found[goal][0], goal))
        route.edges.update(found[node][2])


def trace(line: dict, finder: Finder) -> Route:
    route = Route()
    groups: dict[str | None, list[str]] = defaultdict(list)
    for row in line["stations"]:
        groups[row["branch"]].append(row["station"])
    for branch, chain in groups.items():
        if branch is None or branch.startswith("part-"):
            follow(chain + chain[:1] if line["loop"] and branch is None else chain, finder, route)
    ends = {one["id"]: one["from"] for one in line.get("branches", ())}
    for branch, chain in groups.items():
        if branch is not None and not branch.startswith("part-"):
            for station in chain:
                attach(station, ends.get(branch, branch), finder, route)
    connect(line, finder, route)
    if line["name_kind"] == "official":
        route.edges |= loops(line, finder, route)
    return route


def loops(line: dict, finder: Finder, route: Route) -> set[int]:
    coords = {row["station"]: finder.point(row["station"]) for row in line["stations"]}
    paths = shapes.chains(line, coords)
    if not paths:
        return set()
    bounds = shapes.box(paths)
    extra = {
        index
        for index, edge in enumerate(finder.rails.edges)
        if edge.shinkansen == finder.shinkansen
        and edge.names & finder.names
        and index not in route.edges
        and shapes.inside(edge.points[0], bounds)
        and any(all(shapes.near_chain(end[1], chain) for end in edge.ends) for chain in paths)
    }
    missed = [point for station, point in coords.items() if not finder.platforms(station)]
    return pruned(extra, finder.rails, route, missed)


def beside(extra: set[int], rails: Rails, missed: list[tuple[float, float]]) -> set[Node]:
    return {
        node
        for index in extra
        for node in rails.edges[index].ends
        if any(distance_km((node[1][1], node[1][0]), point) <= BESIDE_KM for point in missed)
    }


def pruned(extra: set[int], rails: Rails, route: Route, missed: list[tuple[float, float]]) -> set[int]:
    kept = set(extra)
    fixed = {node for index in route.edges for node in rails.edges[index].ends} | beside(extra, rails, missed)
    if route.breaks:
        kept -= {index for index in extra if tail(index, extra, rails, fixed) and rails.edges[index].km < TAIL_KM}
        return kept
    degree: dict[Node, list[int]] = defaultdict(list)
    for index in kept:
        for node in rails.edges[index].ends:
            degree[node].append(index)
    loose = [node for node, found in degree.items() if len(found) == 1 and node not in fixed]
    while loose:
        node = loose.pop()
        for index in [i for i in degree[node] if i in kept]:
            kept.discard(index)
            for end in rails.edges[index].ends:
                degree[end].remove(index)
                if len(degree[end]) == 1 and end not in fixed:
                    loose.append(end)
    return kept


def tail(index: int, extra: set[int], rails: Rails, fixed: set[Node]) -> bool:
    return any(
        node not in fixed and not any(other in extra and other != index for other, _ in rails.graph[node])
        for node in rails.edges[index].ends
    )

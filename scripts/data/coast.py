from collections.abc import Iterable, Iterator

import n03
from geo import distance_km

WET_M = 500

Point = tuple[float, float]
Walk = tuple[Point, Point]
Span = tuple[float, float]


def crossings(walk: Walk, ring: list[list[float]]) -> Iterator[float]:
    (y0, x0), (y1, x1) = walk
    dx, dy = x1 - x0, y1 - y0
    side = [(p[0] - x0) * dy - (p[1] - y0) * dx for p in ring]
    for index in range(len(ring)):
        before, after = side[index - 1], side[index]
        if (before > 0) == (after > 0):
            continue
        share = before / (before - after)
        ax, ay = ring[index - 1][0], ring[index - 1][1]
        x, y = ax + share * (ring[index][0] - ax), ay + share * (ring[index][1] - ay)
        along = ((x - x0) * dx + (y - y0) * dy) / (dx * dx + dy * dy)
        if 0 < along < 1:
            yield along


def land_spans(walk: Walk, rings: list[list[list[float]]]) -> list[Span]:
    cuts = sorted(cut for ring in rings for cut in crossings(walk, ring))
    edges = [0.0, *cuts, 1.0]
    first = 0 if n03.in_polygon(walk[0], rings) else 1
    return [(edges[i], edges[i + 1]) for i in range(first, len(edges) - 1, 2)]


def longest_gap(spans: list[Span]) -> float:
    reached, longest = 0.0, 0.0
    for start, end in sorted(spans):
        longest = max(longest, start - reached)
        reached = max(reached, end)
    return max(longest, 1.0 - reached)


def overlaps(first: tuple, second: tuple) -> bool:
    return first[0] <= second[2] and second[0] <= first[2] and first[1] <= second[3] and second[1] <= first[3]


def box_of(walk: Walk) -> tuple[float, float, float, float]:
    lats, lons = zip(*walk, strict=True)
    return min(lats), min(lons), max(lats), max(lons)


def all_polygons(contents: Iterable[bytes]) -> Iterator[list[list[list[float]]]]:
    for content in contents:
        for feature in n03.features(content):
            yield from n03.polygons(feature["geometry"])


def land_under(walks: dict, contents: Iterable[bytes]) -> dict:
    cells: dict[tuple[int, int], set] = {}
    boxes = {key: box_of(walk) for key, walk in walks.items() if walk[0] != walk[1]}
    for key, box in boxes.items():
        for corner in ((box[0], box[1]), (box[0], box[3]), (box[2], box[1]), (box[2], box[3])):
            cells.setdefault(n03.cell(*corner), set()).add(key)
    spans: dict = {key: [] for key in boxes}
    for rings in all_polygons(contents):
        box = n03.bounds(rings[0])
        for key in set(n03.candidates(cells, box)):
            if overlaps(boxes[key], box):
                spans[key] += land_spans(walks[key], rings)
    return spans


def over_water(walks: dict, contents: Iterable[bytes]) -> frozenset:
    spans = land_under(walks, contents)
    lengths = {key: distance_km(*walks[key]) * 1000 for key in spans}
    return frozenset(key for key, found in spans.items() if longest_gap(found) * lengths[key] >= WET_M)

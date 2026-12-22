import math
from dataclasses import dataclass

import rails
import shapes
from rails import Platform, Point, metres

CLUSTER_M = 200.0
ROUNDS = 4
APART_M = 12.0


@dataclass(frozen=True)
class Pin:
    point: Point
    feet: dict[Platform, Point]


def foot(point: Point, path: tuple[Point, ...]) -> tuple[Point, float]:
    scale = math.cos(math.radians(point[1]))
    best = (math.inf, path[0], 0.0)
    walked = 0.0
    for a, b in zip(path, path[1:], strict=False):
        dx, dy = (b[0] - a[0]) * scale, b[1] - a[1]
        length = dx * dx + dy * dy
        t = ((point[0] - a[0]) * scale * dx + (point[1] - a[1]) * dy) / length if length else 0.0
        t = max(0.0, min(1.0, t))
        near = a[0] + t * (b[0] - a[0]), a[1] + t * (b[1] - a[1])
        away = metres(point, near)
        if away < best[0]:
            best = (away, near, walked + metres(a, near) / 1000)
        walked += metres(a, b) / 1000
    return best[1], best[2]


def mean(points: list[Point]) -> Point:
    return sum(p[0] for p in points) / len(points), sum(p[1] for p in points) / len(points)


def pin(platforms: set[Platform]) -> Pin:
    found = sorted(platforms, key=lambda p: (p.middle, p.name))
    heart = min(found, key=lambda p: (sum(min(metres(p.middle, q.middle), 2 * CLUSTER_M) for q in found), p.middle))
    core = [p for p in found if metres(p.middle, heart.middle) <= CLUSTER_M]
    point = mean([p.middle for p in core])
    for _ in range(ROUNDS):
        point = mean([foot(point, p.points)[0] for p in core])
    point = rounded(point)
    return Pin(point, {p: rounded(foot(point, p.points)[0]) for p in found})


def rounded(point: Point) -> Point:
    return round(point[0], 6), round(point[1], 6)


def link(place: Pin) -> list[Point]:
    feet = sorted({f for f in place.feet.values() if metres(place.point, f) >= APART_M})
    return [point for f in feet for point in (place.point, f)] + ([place.point] if feet else [])


def ending(points: list[Point], platform: Platform, stop: Point) -> list[Point]:
    whole = list(platform.points)
    half = shapes.length_km(whole) / 2
    first, second = rails.cut(whole, half)
    entry = first if points[-len(first) :] == first else second[::-1]
    if points[-len(entry) :] != entry:
        return points
    track = whole if entry is first else whole[::-1]
    along = foot(stop, tuple(track))[1]
    reached, _ = rails.cut(track, along)
    return points[: -len(entry)] + (reached if along else [track[0]])

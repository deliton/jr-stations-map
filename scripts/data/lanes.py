import math
from collections import defaultdict
from itertools import combinations

from rails import Edge, Node, Point, Rails, metres

LOOK_M = 400.0
SHARP = 2.0

Step = tuple[int, bool]


def oriented(edge: Edge, forward: bool) -> tuple[Point, ...]:
    return edge.points if forward else edge.points[::-1]


def finish(rails: Rails, step: Step) -> Node:
    return rails.edges[step[0]].ends[1 if step[1] else 0]


def heading(points: tuple[Point, ...], reach: float = LOOK_M) -> tuple[float, float]:
    start = points[0]
    end = next((point for point in points[1:] if metres(start, point) >= reach), points[-1])
    return (end[0] - start[0]) * math.cos(math.radians(start[1])), end[1] - start[1]


def turn(before: tuple[float, float], after: tuple[float, float]) -> float:
    return math.atan2(before[0] * after[1] - before[1] * after[0], before[0] * after[0] + before[1] * after[1])


def arrival(points: tuple[Point, ...]) -> tuple[float, float]:
    back = heading(points[::-1], LOOK_M / 10)
    return -back[0], -back[1]


def trails(rails: Rails, edges: set[int]) -> list[list[Step]]:
    left = set(edges)
    degree: dict[Node, int] = defaultdict(int)
    for index in edges:
        for node in rails.edges[index].ends:
            degree[node] += 1
    ends = sorted((node for node, count in degree.items() if count != 2), key=lambda node: (degree[node], node))
    found = []
    for node in ends:
        while path := trail(rails, node, left):
            found.append(path)
    while left:
        found.append(trail(rails, rails.edges[min(left)].ends[0], left))
    return found


def trail(rails: Rails, node: Node, left: set[int]) -> list[Step]:
    path: list[Step] = []
    while options := exits(rails, node, left):
        step = min(options, key=lambda option: bend(rails, path, option))
        if bend(rails, path, step) > SHARP:
            break
        path.append(step)
        left.discard(step[0])
        node = finish(rails, step)
    return path


def exits(rails: Rails, node: Node, edges: set[int]) -> list[Step]:
    return sorted((index, rails.edges[index].ends[0] == node) for index, _ in rails.graph[node] if index in edges)


def bend(rails: Rails, path: list[Step], step: Step) -> float:
    if not path:
        return 0.0
    before = arrival(oriented(rails.edges[path[-1][0]], path[-1][1]))
    return abs(turn(before, heading(oriented(rails.edges[step[0]], step[1]), LOOK_M / 10)))


def ahead(rails: Rails, node: Node, edges: set[int]) -> tuple[float, float] | None:
    options = exits(rails, node, edges)
    if len(options) != 1:
        return None
    points = list(oriented(rails.edges[options[0][0]], options[0][1]))
    left = edges - {options[0][0]}
    while metres(points[0], points[-1]) < LOOK_M:
        following = exits(rails, finish(rails, options[0]), left)
        if len(following) != 1:
            break
        options = following
        left -= {options[0][0]}
        points += oriented(rails.edges[options[0][0]], options[0][1])[1:]
    return heading(tuple(points))


def side(rails: Rails, path: list[Step], first: set[int], second: set[int]) -> float:
    shared = first & second
    last = path[-1]
    came = arrival(oriented(rails.edges[last[0]], last[1]))
    node = finish(rails, last)
    ways = [ahead(rails, node, edges - shared) for edges in (first, second)]
    if None in ways:
        return 0.0
    return turn(came, ways[1]) - turn(came, ways[0])


def reverse(path: list[Step]) -> list[Step]:
    return [(index, not forward) for index, forward in reversed(path)]


def sides(rails: Rails, seen: dict[str, set[int]]) -> dict[int, dict[tuple[str, str], int]]:
    result: dict[int, dict[tuple[str, str], int]] = defaultdict(dict)
    for first, second in combinations(sorted(seen), 2):
        for path in trails(rails, seen[first] & seen[second]):
            score = side(rails, path, seen[first], seen[second])
            score = score or -side(rails, reverse(path), seen[first], seen[second])
            right = 1 if score >= 0 else -1
            for index, forward in path:
                result[index][(first, second)] = right if forward else -right
    return result


def lanes(rails: Rails, seen: dict[str, set[int]]) -> dict[int, dict[str, float]]:
    on: dict[int, list[str]] = defaultdict(list)
    for line in sorted(seen):
        for index in seen[line]:
            on[index].append(line)
    pairs = sides(rails, seen)
    result = {}
    for index, found in on.items():
        wins = dict.fromkeys(found, 0)
        for (first, second), right in pairs.get(index, {}).items():
            wins[first] += right
            wins[second] -= right
        ranked = sorted(found, key=lambda line: (wins[line], line))
        result[index] = {line: rank - (len(ranked) - 1) / 2 for rank, line in enumerate(ranked)}
    return result

from collections import defaultdict

from geo import distance_km

ZOOMS = {0: 0.002, 10: 0.0002}
SNAP = 4
MIN_COVERAGE = 0.5
JOIN_GAP = 0.001
BASE_TOLERANCE_KM = 0.3
SEGMENT_TOLERANCE = 0.2
BOX_MARGIN = 0.05

Point = tuple[float, float]


def normalized(name: str) -> str:
    return name.replace("JR", "").replace("本線", "線").strip()


def by_name(sections: list[dict]) -> dict[tuple[str, bool, str], list[list[Point]]]:
    index: dict[tuple[str, bool, str], list[list[Point]]] = defaultdict(list)
    for section in sections:
        index[(section["operator"], section["shinkansen"], normalized(section["name"]))].append(section["points"])
    return index


def segment_distance(point: Point, a: Point, b: Point) -> float:
    ax, ay, bx, by, px, py = a[1], a[0], b[1], b[0], point[0], point[1]
    dx, dy = bx - ax, by - ay
    length = dx * dx + dy * dy
    t = 0.0 if length == 0 else max(0.0, min(1.0, ((px - ax) * dx + (py - ay) * dy) / length))
    return distance_km((py, px), (ay + t * dy, ax + t * dx))


def near_chain(point: Point, chain: list[Point]) -> bool:
    for a, b in zip(chain, chain[1:], strict=False):
        allowed = BASE_TOLERANCE_KM + SEGMENT_TOLERANCE * distance_km(a, b)
        if segment_distance(point, a, b) <= allowed:
            return True
    return False


def chains(line: dict, coords: dict[str, Point]) -> list[list[Point]]:
    groups: dict[str | None, list[Point]] = defaultdict(list)
    for row in line["stations"]:
        groups[row["branch"]].append(coords[row["station"]])
    return [chain for chain in groups.values() if len(chain) > 1]


def box(paths: list[list[Point]]) -> tuple[float, float, float, float]:
    lats = [p[0] for path in paths for p in path]
    lons = [p[1] for path in paths for p in path]
    return min(lats) - BOX_MARGIN, max(lats) + BOX_MARGIN, min(lons) - BOX_MARGIN, max(lons) + BOX_MARGIN


def inside(point: Point, bounds: tuple[float, float, float, float]) -> bool:
    return bounds[0] <= point[1] <= bounds[1] and bounds[2] <= point[0] <= bounds[3]


def along(line: dict, candidates: list[dict], coords: dict[str, Point]) -> list[list[Point]]:
    paths = chains(line, coords)
    if not paths:
        return []
    bounds = box(paths)
    found = []
    for section in candidates:
        if not inside(section["points"][0], bounds):
            continue
        if any(follows(section["points"], chain) for chain in paths):
            found.append(section["points"])
    return found


def follows(points: list[Point], chain: list[Point]) -> bool:
    return near_chain(points[0], chain) and near_chain(points[-1], chain)


def reaches(points: list[Point], paths: list[list[Point]]) -> bool:
    return all(any(near_chain(end, chain) for chain in paths) for end in (points[0], points[-1]))


def across(line: dict, candidates: list[dict], coords: dict[str, Point]) -> list[list[Point]]:
    paths = chains(line, coords)
    if not paths:
        return []
    bounds = box(paths)
    every = paths + [[coords[station] for station in pair] for pair in line.get("links", ())]
    near = [section["points"] for section in candidates if inside(section["points"][0], bounds)]
    return [points for points in near if not any(follows(points, chain) for chain in paths) and reaches(points, every)]


def same_kind(line: dict, sections: list[dict]) -> list[dict]:
    shinkansen = line["kind"] == "shinkansen"
    return [s for s in sections if s["operator"] == line["operator"] and s["shinkansen"] == shinkansen]


def length_km(path: list[Point]) -> float:
    return sum(distance_km((a[1], a[0]), (b[1], b[0])) for a, b in zip(path, path[1:], strict=False))


def chain_km(line: dict, coords: dict[str, Point]) -> float:
    return sum(sum(distance_km(a, b) for a, b in zip(chain, chain[1:], strict=False)) for chain in chains(line, coords))


def snap(point: Point) -> Point:
    return round(point[0], SNAP), round(point[1], SNAP)


def merge(pieces: list[list[Point]]) -> list[list[Point]]:
    ends: dict[Point, list[int]] = defaultdict(list)
    for index, piece in enumerate(pieces):
        ends[snap(piece[0])].append(index)
        ends[snap(piece[-1])].append(index)
    used: set[int] = set()
    merged = []
    starts = [i for i, p in enumerate(pieces) if len(ends[p[0]]) != 2 or len(ends[p[-1]]) != 2] + list(
        range(len(pieces))
    )
    for start in starts:
        if start not in used:
            merged.append(extend(start, pieces, ends, used))
    return merged


def extend(start: int, pieces: list[list[Point]], ends: dict[Point, list[int]], used: set[int]) -> list[Point]:
    used.add(start)
    piece = pieces[start]
    path = list(piece if len(ends[snap(piece[0])]) != 2 else piece[::-1])
    while True:
        tail = snap(path[-1])
        following = [i for i in ends[tail] if i not in used]
        if len(ends[tail]) != 2 or not following:
            return path
        nxt = following[0]
        used.add(nxt)
        piece = pieces[nxt]
        path += piece[1:] if snap(piece[0]) == tail else piece[::-1][1:]


def gap(a: Point, b: Point) -> float:
    return max(abs(a[0] - b[0]), abs(a[1] - b[1]))


def endpoint_pairs(paths: list[list[Point]]) -> list[tuple[float, int, int, int, int]]:
    cells: dict[tuple[int, int], list[tuple[int, int]]] = defaultdict(list)
    for index, path in enumerate(paths):
        for side in (0, 1):
            point = path[-side]
            cells[(int(point[0] // JOIN_GAP), int(point[1] // JOIN_GAP))].append((index, side))
    pairs = []
    for (cx, cy), members in cells.items():
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                pairs += close(paths, members, cells.get((cx + dx, cy + dy), []))
    return sorted(set(pairs))


def close(paths: list[list[Point]], members: list[tuple[int, int]], others: list[tuple[int, int]]) -> list[tuple]:
    found = []
    for i, side_i in members:
        for j, side_j in others:
            distance = gap(paths[i][-side_i], paths[j][-side_j])
            if i < j and distance <= JOIN_GAP:
                found.append((distance, i, side_i, j, side_j))
    return found


def root(parents: list[int], node: int) -> int:
    while parents[node] != node:
        parents[node] = parents[parents[node]]
        node = parents[node]
    return node


def links(paths: list[list[Point]]) -> dict[tuple[int, int], tuple[int, int]]:
    parents = list(range(len(paths)))
    linked: dict[tuple[int, int], tuple[int, int]] = {}
    for _, i, side_i, j, side_j in endpoint_pairs(paths):
        if (i, side_i) in linked or (j, side_j) in linked or root(parents, i) == root(parents, j):
            continue
        linked[(i, side_i)] = (j, side_j)
        linked[(j, side_j)] = (i, side_i)
        parents[root(parents, i)] = root(parents, j)
    return linked


def join(paths: list[list[Point]]) -> list[list[Point]]:
    linked = links(paths)
    used: set[int] = set()
    joined = []
    for start in [i for i in range(len(paths)) if (i, 0) not in linked or (i, 1) not in linked]:
        if start in used:
            continue
        side = 0 if (start, 0) not in linked else 1
        chain, node = [], (start, side)
        while node is not None:
            index, entry = node
            used.add(index)
            chain += paths[index] if entry == 0 else paths[index][::-1]
            node = linked.get((index, 1 - entry))
        joined.append(chain)
    return joined


def simplify(points: list[Point], tolerance: float) -> list[Point]:
    keep = [False] * len(points)
    keep[0] = keep[-1] = True
    stack = [(0, len(points) - 1)]
    while stack:
        first, last = stack.pop()
        best, index = 0.0, first
        for i in range(first + 1, last):
            gap = offset(points[i], points[first], points[last])
            if gap > best:
                best, index = gap, i
        if best > tolerance:
            keep[index] = True
            stack += [(first, index), (index, last)]
    return [point for point, kept in zip(points, keep, strict=True) if kept]


def offset(point: Point, a: Point, b: Point) -> float:
    dx, dy = b[0] - a[0], b[1] - a[1]
    length = dx * dx + dy * dy
    t = 0.0 if length == 0 else max(0.0, min(1.0, ((point[0] - a[0]) * dx + (point[1] - a[1]) * dy) / length))
    return ((point[0] - a[0] - t * dx) ** 2 + (point[1] - a[1] - t * dy) ** 2) ** 0.5


def encode_number(value: int) -> str:
    value = ~(value << 1) if value < 0 else value << 1
    chunks = []
    while value >= 0x20:
        chunks.append(chr((0x20 | (value & 0x1F)) + 63))
        value >>= 5
    chunks.append(chr(value + 63))
    return "".join(chunks)


def encode(points: list[Point]) -> str:
    result, last_lat, last_lon = [], 0, 0
    for lon, lat in points:
        lat_e5, lon_e5 = round(lat * 1e5), round(lon * 1e5)
        result.append(encode_number(lat_e5 - last_lat) + encode_number(lon_e5 - last_lon))
        last_lat, last_lon = lat_e5, lon_e5
    return "".join(result)


def shape(line: dict, index: dict, sections: list[dict]) -> tuple[str, list[dict]]:
    key = (line["operator"], line["kind"] == "shinkansen", normalized(line["name_ja"]))
    named = [{"points": points} for points in index.get(key, [])]
    return ("name", named) if named else ("nearby", same_kind(line, sections))


def covers(pieces: list[list[Point]], line: dict, coords: dict[str, Point]) -> bool:
    return bool(pieces) and sum(length_km(p) for p in pieces) >= MIN_COVERAGE * chain_km(line, coords)


def match(lines: list[dict], sections: list[dict], coords: dict[str, Point]) -> list[dict]:
    index = by_name(sections)
    shapes = []
    for line in lines:
        method, candidates = shape(line, index, sections)
        pieces = along(line, candidates, coords)
        if not covers(pieces, line, coords):
            continue
        links = across(line, candidates, coords) if method == "name" else []
        merged = join(merge(pieces)) + join(merge(links))
        for zoom, tolerance in ZOOMS.items():
            encoded = [encode(simplify(path, tolerance)) for path in merged]
            row = {"id": f"{line['id']} {zoom}", "line": line["id"], "zoom": zoom, "match": method}
            shapes.append({**row, "polylines": encoded})
    return shapes

import math
from collections import defaultdict

import shapes
import transfers
from geo import distance_km

MATCH_KM = 0.5
TRACK_KM = 0.3
MARGIN = 0.01
SHINKANSEN = "新幹線"

Point = tuple[float, float]
Key = tuple[str, bool, str]


def key_of(entry: dict, name: str) -> Key:
    return entry["operator"], entry["shinkansen"], shapes.normalized(name)


def paths(sections: list[dict]) -> dict[Key, list[list[Point]]]:
    pieces: dict[Key, list[list[Point]]] = defaultdict(list)
    for section in sections:
        pieces[key_of(section, section["name"])].append([(lat, lon) for lon, lat in section["points"]])
    return {
        key: [shapes.simplify(path, shapes.ZOOMS[10]) for path in shapes.join(shapes.merge(found))]
        for key, found in pieces.items()
    }


def item_for(key: Key, items: dict[str, dict], known: dict[tuple[str, str], set[frozenset]]) -> str | None:
    operator, shinkansen, name = key
    found = [
        item["id"]
        for item in items.values()
        if item["name_ja"]
        and shapes.normalized(item["name_ja"]) == name
        and (SHINKANSEN in item["name_ja"]) == shinkansen
        and (operator in item["operators"] or not item["operators"])
    ]
    return max(found, key=lambda qid: (len(known.get((qid, operator), ())), -int(qid[1:])), default=None)


def station_for(feature: dict, by_name: dict[str, list[str]], stations: dict[str, dict], known: set[str]) -> str | None:
    near = [
        sid
        for sid in by_name.get(transfers.base_name(feature["name"]), [])
        if feature["operator"] in stations[sid]["operators"]
        and distance_km((stations[sid]["lat"], stations[sid]["lon"]), feature["point"]) <= MATCH_KM
    ]
    return min(
        near,
        key=lambda sid: (
            sid not in known,
            stations[sid]["parent_id"] is None,
            distance_km((stations[sid]["lat"], stations[sid]["lon"]), feature["point"]),
        ),
        default=None,
    )


def foot(point: Point, a: Point, b: Point) -> tuple[Point, float]:
    scale = math.cos(math.radians(point[0]))
    dx, dy = (b[1] - a[1]) * scale, b[0] - a[0]
    length = dx * dx + dy * dy
    t = 0.0 if length == 0 else ((point[1] - a[1]) * scale * dx + (point[0] - a[0]) * dy) / length
    t = max(0.0, min(1.0, t))
    return (a[0] + t * (b[0] - a[0]), a[1] + t * (b[1] - a[1])), t


def position(point: Point, path: list[Point]) -> tuple[float, float]:
    best = (math.inf, 0.0)
    walked = 0.0
    for a, b in zip(path, path[1:], strict=False):
        length = distance_km(a, b)
        nearest, t = foot(point, a, b)
        offset = distance_km(point, nearest)
        if offset < best[0]:
            best = (offset, walked + t * length)
        walked += length
    return best


def near_box(point: Point, path: list[Point]) -> bool:
    lats = [p[0] for p in path]
    lons = [p[1] for p in path]
    return min(lats) - MARGIN <= point[0] <= max(lats) + MARGIN and min(lons) - MARGIN <= point[1] <= max(lons) + MARGIN


def ordered(members: dict[str, Point], found: list[list[Point]]) -> set[frozenset]:
    pairs: set[frozenset] = set()
    for path in found:
        on = []
        for sid, point in members.items():
            if not near_box(point, path):
                continue
            offset, along = position(point, path)
            if offset <= TRACK_KM:
                on.append((along, sid))
        on.sort()
        pairs |= {frozenset((a, b)) for (_, a), (_, b) in zip(on, on[1:], strict=False) if a != b}
    return pairs


def edges(
    stations: dict[str, dict],
    usable: set[str],
    items: dict[str, dict],
    known: dict[tuple[str, str], set[frozenset]],
    sections: list[dict],
    features: list[dict],
) -> dict[tuple[str, str], set[frozenset]]:
    by_name: dict[str, list[str]] = defaultdict(list)
    for sid in sorted(usable):
        by_name[transfers.base_name(stations[sid]["name_ja"])].append(sid)
    tracks = paths(sections)
    members: dict[tuple[str, str], dict[str, Point]] = defaultdict(dict)
    keys: dict[tuple[str, str], Key] = {}
    for feature in features:
        key = key_of(feature, feature["line"])
        line = item_for(key, items, known)
        if line is None or key not in tracks:
            continue
        on_line = {sid for pair in known.get((line, key[0]), ()) for sid in pair}
        station = station_for(feature, by_name, stations, on_line)
        if station is not None:
            members[(line, key[0])].setdefault(station, feature["point"])
            keys[(line, key[0])] = key
    anchors: dict[str, dict[str, Point]] = defaultdict(dict)
    for feature in features:
        station = station_for(feature, by_name, stations, set())
        if station is not None:
            anchors[feature["operator"]].setdefault(station, feature["point"])
    for line, found in members.items():
        ends = [point for path in tracks[keys[line]] for point in (path[0], path[-1])]
        for station, point in anchors[line[1]].items():
            if station not in found and any(distance_km(point, end) <= TRACK_KM for end in ends):
                found[station] = point
    return {line: ordered(found, tracks[keys[line]]) for line, found in sorted(members.items())}

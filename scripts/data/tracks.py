import argparse
import sys
from collections import defaultdict
from dataclasses import dataclass
from pathlib import Path

import dataset
import lanes
import mlit
import pins
import rails
import routes
import shapes
from pins import Pin
from rails import Node, Platform, Point, Rails, metres
from routes import Route

LEVELS = {0: 0.002, 10: 0.0002, 14: 0.00001}
NEAR = 14
CHUNK_M = 20000.0
CLEAR_M = 1000.0
REACH_M = 5000.0
SIDE_M = 300.0

Corner = tuple[Point, float]


@dataclass(frozen=True)
class Network:
    rails: Rails
    routes: dict[str, Route]
    seen: dict[str, set[int]]
    lanes: dict[int, dict[str, float]]


def network(lines: list[dict], stations: list[dict], sections: list[dict], features: list[dict]) -> Network:
    track = rails.build(sections, features)
    by_id = {station["id"]: station for station in stations}
    known = {line["id"]: line for line in lines}
    found = {}
    for line in lines:
        finder = routes.Finder(track, by_id, routes.names_of(line, known), line["kind"] == "shinkansen")
        found[line["id"]] = routes.trace(line, finder)
    seen = visible(track, lines, found)
    return Network(track, found, seen, lanes.lanes(track, seen))


def visible(track: Rails, lines: list[dict], found: dict[str, Route]) -> dict[str, set[int]]:
    result = {}
    for line in lines:
        route = found[line["id"]]
        covers = {row.get("covered_by") for row in line["stations"]} if line["name_kind"] == "official" else set()
        hidden = {index for cover in covers if cover in found for index in found[cover].edges}
        own = {row["station"] for row in line["stations"] if not row.get("covered_by")}
        nodes = {node for station in own for node in route.stops.get(station, ())}
        parts = pieces(track, route.edges - hidden)
        kept = [part for part in parts if not hidden or nodes & ends(track, part)]
        result[line["id"]] = set().union(*kept)
    return result


def ends(track: Rails, edges: set[int]) -> set[Node]:
    return {node for index in edges for node in track.edges[index].ends}


def pieces(track: Rails, edges: set[int]) -> list[set[int]]:
    left = set(edges)
    found = []
    while left:
        part = {left.pop()}
        queue = list(part)
        while queue:
            near = {other for node in track.edges[queue.pop()].ends for other, _ in track.graph[node]} & left
            left -= near
            part |= near
            queue += near
        found.append(part)
    return found


def stops(net: Network) -> dict[str, set[Platform]]:
    result: dict[str, set[Platform]] = defaultdict(set)
    for line, route in net.routes.items():
        for station, nodes in route.stops.items():
            for node in nodes:
                if any(index in net.seen[line] for index, _ in net.rails.graph[node]):
                    result[station].add(net.rails.at[node])
    return result


def beside(net: Network, line: str, point: Point) -> Point | None:
    kept = [net.rails.edges[index].points for index in net.seen[line]]
    near = [pins.foot(point, points)[0] for points in kept if metres(points[0], point) <= REACH_M]
    best = min(near, key=lambda foot: metres(foot, point), default=None)
    return best if best and metres(best, point) <= SIDE_M else None


def unmatched(net: Network, lines: list[dict], stations: list[dict], places: dict[str, Pin]) -> dict[str, Pin]:
    points = {s["id"]: (s["lon"], s["lat"]) for s in stations if s["lat"] is not None}
    found = {}
    for line in lines:
        for station in {row["station"] for row in line["stations"]} - set(places) - set(found):
            foot = beside(net, line["id"], points[station])
            if foot:
                found[station] = Pin(pins.rounded(foot), {})
    return found


def corners(net: Network, line: str, path: list[lanes.Step]) -> list[Corner]:
    result: list[Corner] = []
    for index, forward in path:
        lane = net.lanes[index][line] * (1 if forward else -1)
        points = lanes.oriented(net.rails.edges[index], forward)
        result += [(point, lane) for point in (points if not result else points[1:])]
    return result


def paths(net: Network, line: str, ends: dict[Node, Point]) -> list[list[Corner]]:
    kind = {net.rails.edges[index].shinkansen for index in net.seen[line]}
    found = []
    for path in lanes.trails(net.rails, net.seen[line]):
        corner = corners(net, line, path)
        for _ in range(2):
            corner = stopped(corner, net.rails, next(iter(kind)), ends)
            corner = [(point, -lane) for point, lane in reversed(corner)]
        if len({point for point, _ in corner}) > 1:
            found.append(corner)
    return found


def stopped(corner: list[Corner], track: Rails, shinkansen: bool, ends: dict[Node, Point]) -> list[Corner]:
    node = shinkansen, corner[-1][0]
    if node not in ends:
        return corner
    points = pins.ending([point for point, _ in corner], track.at[node], ends[node])
    values = [lane for _, lane in corner]
    values = values[: len(points)] + values[-1:] * (len(points) - len(values))
    return list(zip(points, values, strict=True))


def runs(corner: list[Corner]) -> list[tuple[list[Point], float]]:
    result: list[tuple[list[Point], float]] = []
    for point, lane in corner[1:]:
        if not result or result[-1][1] != lane:
            start = result[-1][0][-1] if result else corner[0][0]
            result.append(([start], lane))
        result[-1][0].append(point)
    return result


def simplified(corner: list[Corner], tolerance: float) -> tuple[list[Point], list[tuple[int, float]]]:
    points: list[Point] = []
    marks = []
    for run, lane in runs(corner):
        kept = shapes.simplify(run, tolerance)
        marks.append((max(0, len(points) - 1), lane))
        points += kept if not points else kept[1:]
    return points, marks


def chunks(points: list[Point], marks: list[tuple[int, float]]) -> list[tuple[int, int]]:
    changes = [points[index] for index, _ in marks[1:]]
    result = []
    start, walked = 0, 0.0
    for index in range(1, len(points)):
        walked += metres(points[index - 1], points[index])
        if walked >= CHUNK_M and all(metres(points[index], change) >= CLEAR_M for change in changes):
            result.append((start, index))
            start, walked = index, 0.0
    if start < len(points) - 1:
        result.append((start, len(points) - 1))
    return result


def piece(points: list[Point], marks: list[tuple[int, float]], start: int, end: int) -> dict:
    part = points[start : end + 1]
    before = [lane for index, lane in marks if index <= start]
    kept = [(0, before[-1])] + [(index - start, lane) for index, lane in marks if start < index < end]
    lats, lons = [p[1] for p in part], [p[0] for p in part]
    return {
        "polyline": shapes.encode(part),
        "lanes": " ".join(f"{index}:{lane:g}" for index, lane in kept) if any(lane for _, lane in kept) else None,
        "box": [round(value, 5) for value in (min(lats), max(lats), min(lons), max(lons))],
    }


def track_rows(net: Network, ends: dict[str, dict[Node, Point]]) -> list[dict]:
    rows = []
    for line in net.routes:
        found = paths(net, line, ends[line])
        for level, tolerance in LEVELS.items():
            parts = []
            for corner in found:
                laned = corner if level == NEAR else [(point, 0.0) for point, _ in corner]
                points, marks = simplified(laned, tolerance)
                spans = chunks(points, marks) if level == NEAR else [(0, len(points) - 1)]
                parts += [piece(points, marks, *span) for span in spans]
            rows += [
                {"id": f"{line} {level} {number}", "line": line, "level": level, **part}
                for number, part in enumerate(parts)
            ]
    return rows


def pin_rows(places: dict[str, Pin]) -> list[dict]:
    return [
        {
            "id": station,
            "lat": place.point[1],
            "lon": place.point[0],
            "link": shapes.encode(pins.link(place)) or None,
        }
        for station, place in sorted(places.items())
    ]


def ends_of(net: Network, places: dict[str, Pin]) -> dict[str, dict[Node, Point]]:
    result: dict[str, dict[Node, Point]] = {}
    for line, route in net.routes.items():
        result[line] = {
            node: places[station].feet[net.rails.at[node]]
            for station, nodes in route.stops.items()
            for node in nodes
            if station in places and net.rails.at[node] in places[station].feet
        }
    return result


def faults(net: Network) -> list[str]:
    return [
        f"{line}: {kind} {start} to {end}"
        for line, route in net.routes.items()
        for kind, found in (("no track from", route.breaks), ("no branch from", route.unreached))
        for start, end in found
    ]


def derive(lines: list[dict], stations: list[dict], sections: list[dict], features: list[dict]) -> dict:
    net = network(lines, stations, sections, features)
    for fault in faults(net):
        print(f"track fault: {fault}")
    places = {station: pins.pin(platforms) for station, platforms in stops(net).items()}
    places |= unmatched(net, lines, stations, places)
    return {"line_tracks": track_rows(net, ends_of(net, places)), "station_pins": pin_rows(places)}


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--data", type=Path, default=Path("data"))
    parser.add_argument("--n02", type=Path, required=True)
    args = parser.parse_args(argv)
    content = args.n02.read_bytes()
    lines, stations = (dataset.read(args.data, name, []) for name in ("lines", "stations"))
    found = derive(lines, stations, mlit.jr_sections(content), mlit.jr_stations(content))
    for name, rows in found.items():
        dataset.write(args.data, name, rows)
        print(f"{name}: {len(rows)} rows")
    return 0


if __name__ == "__main__":
    sys.exit(main())

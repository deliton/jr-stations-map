import math
from collections import defaultdict

import outings
from geo import distance_km

WALK_RADIUS_M = 1500
FAR_WALK_M = 3000
RIDE_WALK_M = 800
WALK_M_PER_MIN = 80
DETOUR = 1.2
MAX_WALK = 12
PER_CATEGORY = 2
MAX_RIDE = 3
MAX_FAR = 6
MAX_STOPS = 2
NEXT_STATION = 1
RIDE_MIN_SITELINKS = 10
CELL_DEG = 0.02

HERITAGE_ORDER = {"world_heritage": 0, "national_treasure": 1}

Point = tuple[float, float]


def walk_minutes(distance_m: int) -> int:
    return max(1, math.ceil(distance_m * DETOUR / WALK_M_PER_MIN))


def cell(point: Point) -> tuple[int, int]:
    return math.floor(point[0] / CELL_DEG), math.floor(point[1] / CELL_DEG)


def grid(places: list[dict]) -> dict[tuple[int, int], list[dict]]:
    cells: dict[tuple[int, int], list[dict]] = defaultdict(list)
    for place in places:
        cells[cell((place["lat"], place["lon"]))].append(place)
    return cells


def within(point: Point, cells: dict, radius_m: int) -> list[tuple[int, dict]]:
    row, col = cell(point)
    reach = range(-2, 3) if radius_m > WALK_RADIUS_M else range(-1, 2)
    nearby = [place for dr in reach for dc in reach for place in cells.get((row + dr, col + dc), ())]
    found = [(round(distance_km(point, (place["lat"], place["lon"])) * 1000), place) for place in nearby]
    return [(metres, place) for metres, place in found if metres <= radius_m]


def heritage_order(place: dict) -> int:
    return HERITAGE_ORDER.get(place["heritage"], len(HERITAGE_ORDER))


def importance(found: tuple[int, dict]) -> tuple:
    metres, place = found
    return (heritage_order(place), -place["sitelinks"], metres, place["id"])


def mixed(ranked: list[tuple[int, dict]]) -> list[tuple[int, dict]]:
    shown: dict[str, int] = defaultdict(int)
    first = []
    for found in ranked:
        if shown[found[1]["category"]] < PER_CATEGORY:
            shown[found[1]["category"]] += 1
            first.append(found)
    chosen = first[:MAX_WALK]
    picked = {found[1]["id"] for found in chosen}
    return chosen + [found for found in ranked if found[1]["id"] not in picked][: MAX_WALK - len(chosen)]


def of_tier(found: list[tuple[int, dict]], tier: int) -> list[tuple[int, dict]]:
    return mixed(sorted((item for item in found if item[1]["tier"] == tier), key=importance))


def by_distance(found: list[tuple[int, dict]]) -> list[tuple[int, dict]]:
    return sorted(found, key=lambda item: (item[0], item[1]["id"]))


def filled(found: list[tuple[int, dict]], limit: int) -> list[tuple[int, dict]]:
    first = of_tier(found, 0)[:limit]
    return first + of_tier(found, outings.NEARBY_KIND)[: limit - len(first)]


def any_place(place: dict) -> bool:
    return True


def on_foot(station: str, context: dict, radius_m: int, wanted=any_place) -> list[tuple[int, dict]]:
    found = within(context["coords"][station], context["cells"], radius_m)
    wet = context["over_water"]
    dry = [(metres, place) for metres, place in found if (station, place["id"]) not in wet and wanted(place)]
    listed = {place.get("qid") for _, place in dry if place["tier"] == 0} - {None}
    return [(metres, place) for metres, place in dry if place["tier"] == 0 or place.get("qid") not in listed]


def walkable(station: str, context: dict) -> list[tuple[int, dict]]:
    found = on_foot(station, context, WALK_RADIUS_M)
    return by_distance(filled(found, MAX_WALK) or of_tier(found, outings.LAST_RESORT))


def worth_a_long_way(place: dict) -> bool:
    return place["tier"] != outings.LAST_RESORT and not place.get("close_only")


def far_walks(station: str, context: dict) -> list[tuple[int, dict]]:
    return by_distance(filled(on_foot(station, context, FAR_WALK_M, worth_a_long_way), MAX_FAR))


def search_radius(point: Point, known: dict) -> int:
    return WALK_RADIUS_M if within(point, known, WALK_RADIUS_M) else FAR_WALK_M


def in_reach(stations: list[dict], places: list[dict], known: list[dict]) -> list[dict]:
    cells, known_cells = grid(places), grid(known)
    points = [(station["lat"], station["lon"]) for station in stations]
    near = {place["id"] for point in points for _, place in within(point, cells, search_radius(point, known_cells))}
    return [place for place in places if place["id"] in near]


def new_walks(stations: list[dict], places: list[dict]) -> dict[tuple[str, str], tuple[Point, Point]]:
    cells, known = grid(places), grid([place for place in places if place["tier"] == 0])
    walks = {}
    for station in stations:
        point = (station["lat"], station["lon"])
        for metres, place in within(point, cells, search_radius(point, known)):
            if place["tier"] or metres > WALK_RADIUS_M:
                walks[station["id"], place["id"]] = (point, (place["lat"], place["lon"]))
    return walks


def neighbours(lines: list[dict]) -> dict[str, set[str]]:
    graph: dict[str, set[str]] = defaultdict(set)
    for line in lines:
        pieces: dict[str | None, list[dict]] = defaultdict(list)
        for row in line["stations"]:
            pieces[row["branch"]].append(row)
        ends = {branch["id"]: branch for branch in line.get("branches", [])}
        for piece, rows in pieces.items():
            branch = ends.get(piece, {"from": None, "to": None})
            own = [row["station"] for row in sorted(rows, key=lambda row: row["seq"])]
            ordered = [station for station in (branch["from"], *own, branch["to"]) if station]
            for first, second in zip(ordered, ordered[1:], strict=False):
                graph[first].add(second)
                graph[second].add(first)
    return graph


def reachable(graph: dict[str, set[str]], start: str, furthest: int = MAX_STOPS) -> dict[str, int]:
    stops = {start: 0}
    frontier = [start]
    for hop in range(1, furthest + 1):
        frontier = sorted({n for station in frontier for n in graph.get(station, ()) if n not in stops})
        stops.update({station: hop for station in frontier})
    del stops[start]
    return stops


def notable(place: dict) -> bool:
    return place["heritage"] is not None or place["sitelinks"] >= RIDE_MIN_SITELINKS


def ride_candidates(stops: dict[str, int], context: dict, taken: set[str], wanted) -> dict:
    best: dict[str, tuple] = {}
    for via in sorted(stops):
        if via not in context["coords"]:
            continue
        for metres, place in on_foot(via, context, RIDE_WALK_M, wanted):
            candidate = (stops[via], metres, via, place)
            if place["id"] not in taken and candidate[:3] < best.get(place["id"], (99,))[:3]:
                best[place["id"]] = candidate
    return best


def by_ride_importance(candidate: tuple) -> tuple:
    hops, metres, _, place = candidate
    return (place["tier"], heritage_order(place), -place["sitelinks"], hops, metres, place["id"])


def rides(station: str, context: dict, taken: set[str], furthest: int = MAX_STOPS, wanted=notable) -> list[tuple]:
    stops = reachable(context["graph"], station, furthest)
    best = ride_candidates(stops, context, taken, wanted)
    chosen = sorted(best.values(), key=by_ride_importance)[:MAX_RIDE]
    return sorted(chosen, key=lambda candidate: (candidate[0], candidate[1], candidate[3]["id"]))


def link_row(station: str, place: dict, metres: int, ride: tuple[str | None, int | None], rank: int) -> dict:
    via, stops = ride
    return {
        "id": f"{station} {place['id']}",
        "station_id": station,
        "place_id": place["id"],
        "distance_m": metres,
        "walk_min": walk_minutes(metres),
        "via_station_id": via,
        "stops": stops,
        "rank": rank,
    }


def ferry_row(station: str, place: dict, ferry: dict, context: dict, rank: int) -> dict:
    metres = round(distance_km(context["coords"][station], (place["lat"], place["lon"])) * 1000)
    return link_row(station, place, metres, (None, None), rank) | {"walk_min": None, "ferry_min": ferry["minutes"]}


def crossings(station: str, context: dict) -> list[dict]:
    ferry = context["ferries"].get(station)
    if ferry is None:
        return []
    found = within((ferry["lat"], ferry["lon"]), context["cells"], ferry["radius_m"])
    return [place for _, place in filled(found, MAX_WALK)]


def ids(walks: list[tuple[int, dict]]) -> set[str]:
    return {place["id"] for _, place in walks}


def chosen_for(station: str, context: dict, across: set[str]) -> tuple[list[tuple[int, dict]], list[tuple]]:
    walks = [found for found in walkable(station, context) if found[1]["id"] not in across]
    trips = rides(station, context, ids(walks) | across)
    if walks or trips or across:
        return walks, trips
    walks = far_walks(station, context)
    return walks, rides(station, context, ids(walks), NEXT_STATION, worth_a_long_way)


def station_links(station: str, context: dict) -> list[dict]:
    across = crossings(station, context)
    walks, trips = chosen_for(station, context, {place["id"] for place in across})
    rows = [link_row(station, place, metres, (None, None), rank) for rank, (metres, place) in enumerate(walks, 1)]
    for place in across:
        rows.append(ferry_row(station, place, context["ferries"][station], context, len(rows) + 1))
    for hops, metres, via, place in trips:
        rows.append(link_row(station, place, metres, (via, hops), len(rows) + 1))
    return rows


def link(
    stations: list[dict],
    lines: list[dict],
    places: list[dict],
    over_water: frozenset[tuple[str, str]] = frozenset(),
    ferries: dict[str, dict] | None = None,
) -> list[dict]:
    coords = {station["id"]: (station["lat"], station["lon"]) for station in stations}
    context = {"coords": coords, "cells": grid(places), "graph": neighbours(lines), "over_water": over_water}
    context["ferries"] = ferries or {}
    rows = [row for station in sorted(coords) for row in station_links(station, context)]
    return sorted(rows, key=lambda row: (row["station_id"], row["rank"]))

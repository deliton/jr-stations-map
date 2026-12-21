import math
from collections import defaultdict

from geo import distance_km

WALK_RADIUS_M = 1500
RIDE_WALK_M = 800
WALK_M_PER_MIN = 80
DETOUR = 1.2
MAX_WALK = 12
PER_CATEGORY = 2
MAX_RIDE = 3
MAX_STOPS = 2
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
    nearby = [place for dr in (-1, 0, 1) for dc in (-1, 0, 1) for place in cells.get((row + dr, col + dc), ())]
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


def walkable(point: Point, cells: dict) -> list[tuple[int, dict]]:
    chosen = mixed(sorted(within(point, cells, WALK_RADIUS_M), key=importance))
    return sorted(chosen, key=lambda found: (found[0], found[1]["id"]))


def neighbours(lines: list[dict]) -> dict[str, set[str]]:
    graph: dict[str, set[str]] = defaultdict(set)
    for line in lines:
        pieces: dict[str | None, list[dict]] = defaultdict(list)
        for row in line["stations"]:
            pieces[row["branch"]].append(row)
        for rows in pieces.values():
            ordered = [row["station"] for row in sorted(rows, key=lambda row: row["seq"])]
            for first, second in zip(ordered, ordered[1:], strict=False):
                graph[first].add(second)
                graph[second].add(first)
    return graph


def reachable(graph: dict[str, set[str]], start: str) -> dict[str, int]:
    stops = {start: 0}
    frontier = [start]
    for hop in range(1, MAX_STOPS + 1):
        frontier = sorted({n for station in frontier for n in graph.get(station, ()) if n not in stops})
        stops.update({station: hop for station in frontier})
    del stops[start]
    return stops


def notable(place: dict) -> bool:
    return place["heritage"] is not None or place["sitelinks"] >= RIDE_MIN_SITELINKS


def ride_candidates(stops: dict[str, int], coords: dict[str, Point], cells: dict, taken: set[str]) -> dict:
    best: dict[str, tuple] = {}
    for via in sorted(stops):
        if via not in coords:
            continue
        for metres, place in within(coords[via], cells, RIDE_WALK_M):
            candidate = (stops[via], metres, via, place)
            if place["id"] not in taken and notable(place) and candidate[:3] < best.get(place["id"], (99,))[:3]:
                best[place["id"]] = candidate
    return best


def by_ride_importance(candidate: tuple) -> tuple:
    hops, metres, _, place = candidate
    return (heritage_order(place), -place["sitelinks"], hops, metres, place["id"])


def rides(station: str, context: dict, taken: set[str]) -> list[tuple]:
    stops = reachable(context["graph"], station)
    best = ride_candidates(stops, context["coords"], context["cells"], taken)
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


def station_links(station: str, context: dict) -> list[dict]:
    walks = walkable(context["coords"][station], context["cells"])
    rows = [link_row(station, place, metres, (None, None), rank) for rank, (metres, place) in enumerate(walks, 1)]
    taken = {place["id"] for _, place in walks}
    for hops, metres, via, place in rides(station, context, taken):
        rows.append(link_row(station, place, metres, (via, hops), len(rows) + 1))
    return rows


def link(stations: list[dict], lines: list[dict], places: list[dict]) -> list[dict]:
    coords = {station["id"]: (station["lat"], station["lon"]) for station in stations}
    context = {"coords": coords, "cells": grid(places), "graph": neighbours(lines)}
    rows = [row for station in sorted(coords) for row in station_links(station, context)]
    return sorted(rows, key=lambda row: (row["station_id"], row["rank"]))

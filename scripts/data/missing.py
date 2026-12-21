from collections import defaultdict

import transfers
import wikidata
from geo import distance_km
from web import request_json

MATCH_KM = 0.5
ONE_PLACE_KM = 1.0
IN_SERVICE = ("open", "suspended")
BATCH = 100
SUFFIX = "駅"


def located(stations: list[dict]) -> dict[str, list[dict]]:
    by_name: dict[str, list[dict]] = defaultdict(list)
    for station in stations:
        if station["lat"] is not None and station["status"] in IN_SERVICE:
            by_name[transfers.match_name(station["name_ja"])].append(station)
    return by_name


def near(found: list[dict], point: tuple[float, float]) -> list[dict]:
    return [station for station in found if distance_km((station["lat"], station["lon"]), point) <= MATCH_KM]


def one_place(points: list[tuple[float, float]]) -> bool:
    return all(distance_km(points[0], point) <= ONE_PLACE_KM for point in points)


def centre(points: list[tuple[float, float]]) -> tuple[float, float]:
    return round(sum(p[0] for p in points) / len(points), 6), round(sum(p[1] for p in points) / len(points), 6)


def by_company(stations: list[dict]) -> dict[tuple[str, str], list[dict]]:
    named: dict[tuple[str, str], list[dict]] = defaultdict(list)
    for station in stations:
        if station["status"] in IN_SERVICE:
            for operator in station["operators"]:
                named[(operator, transfers.match_name(station["name_ja"]))].append(station)
    return named


def spread(features: list[dict]) -> list[dict]:
    kept: list[dict] = []
    for feature in features:
        if not any(distance_km(other["point"], feature["point"]) <= ONE_PLACE_KM for other in kept):
            kept.append(feature)
    return kept


def split(features: list[dict], stations: list[dict]) -> tuple[dict[str, set[str]], dict[str, tuple], list[dict]]:
    by_name = located(stations)
    named = by_company(stations)
    lonely: dict[tuple[str, str], list[dict]] = defaultdict(list)
    places: dict[tuple[str, str], list[tuple[float, float]]] = defaultdict(list)
    seen_near: set[tuple[str, str]] = set()
    joined: dict[str, set[str]] = defaultdict(set)
    for feature in features:
        key = (feature["operator"], transfers.match_name(feature["name"]))
        places[key].append(feature["point"])
        here = near(by_name.get(key[1], []), feature["point"])
        if not here:
            lonely[key].append(feature)
            continue
        seen_near.add(key)
        if not any(feature["operator"] in station["operators"] for station in here):
            nearest = min(here, key=lambda s: distance_km((s["lat"], s["lon"]), feature["point"]))
            joined[nearest["id"]].add(feature["operator"])
    moved: dict[str, tuple[float, float]] = {}
    absent = []
    for key in sorted(places):
        if key not in seen_near and len(named[key]) == 1 and one_place(places[key]):
            moved[named[key][0]["id"]] = centre(places[key])
        else:
            absent += spread(lonely[key])
    return joined, moved, absent


def run_by_others(binding: dict, jr_qids: set[str]) -> bool:
    operators = {wikidata.qid(uri) for uri in (wikidata.value(binding, "runBy") or "").split("|") if uri}
    return bool(operators) and not operators & jr_qids


def candidates_of(bindings: list[dict], jr_qids: set[str]) -> dict[str, list[dict]]:
    return located(
        [
            {**wikidata.parse_station(binding, ""), "others_only": run_by_others(binding, jr_qids)}
            for binding in bindings
            if wikidata.value(binding, "nameJa")
        ]
    )


def best(here: list[dict], point: tuple[float, float]) -> dict:
    return min(here, key=lambda s: (s["others_only"], distance_km((s["lat"], s["lon"]), point), s["id"]))


def look_up(absent: list[dict], jr_qids: set[str], request=request_json) -> list[dict]:
    labels = sorted({name + SUFFIX for feature in absent for name in transfers.spellings(feature["name"])})
    bindings = []
    for start in range(0, len(labels), BATCH):
        bindings += wikidata.run_query(wikidata.labelled_query(labels[start : start + BATCH]), request)
    candidates = candidates_of(bindings, jr_qids)
    found: dict[str, dict] = {}
    for feature in absent:
        here = near(candidates.get(transfers.match_name(feature["name"]), []), feature["point"])
        if not here:
            continue
        station = {key: item for key, item in best(here, feature["point"]).items() if key != "others_only"}
        incoming = {**station, "operators": [feature["operator"]]}
        previous = found.get(station["id"])
        found[station["id"]] = wikidata.merge_station(previous, incoming) if previous else incoming
    return [found[key] for key in sorted(found, key=wikidata.sort_key)]


def placed(station: dict, moved: dict[str, tuple]) -> dict:
    point = moved.get(station["id"])
    if point is None:
        return {**station, "position": "wikidata" if station["lat"] is not None else None}
    return {**station, "lat": point[0], "lon": point[1], "position": "mlit-n02"}


def add(stations: list[dict], features: list[dict], jr_qids: set[str], request=request_json) -> list[dict]:
    joined, moved, absent = split(features, stations)
    known = {station["id"] for station in stations}
    extra = [station for station in look_up(absent, jr_qids, request) if station["id"] not in known] if absent else []
    known |= {station["id"] for station in extra}
    updated = [
        placed({**station, "operators": sorted(set(station["operators"]) | joined.get(station["id"], set()))}, moved)
        for station in stations
    ]
    added = [placed(wikidata.with_parent(station, known), moved) for station in extra]
    return sorted(updated + added, key=lambda station: wikidata.sort_key(station["id"]))

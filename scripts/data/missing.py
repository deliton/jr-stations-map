from collections import defaultdict

import transfers
import wikidata
from geo import distance_km
from web import request_json

MATCH_KM = 0.5
BATCH = 100
SUFFIX = "駅"


def located(stations: list[dict]) -> dict[str, list[dict]]:
    by_name: dict[str, list[dict]] = defaultdict(list)
    for station in stations:
        if station["lat"] is not None:
            by_name[transfers.base_name(station["name_ja"])].append(station)
    return by_name


def near(found: list[dict], point: tuple[float, float]) -> list[dict]:
    return [station for station in found if distance_km((station["lat"], station["lon"]), point) <= MATCH_KM]


def split(features: list[dict], stations: list[dict]) -> tuple[dict[str, set[str]], list[dict]]:
    by_name = located(stations)
    joined: dict[str, set[str]] = defaultdict(set)
    absent: dict[tuple[str, str], dict] = {}
    for feature in features:
        here = near(by_name.get(transfers.base_name(feature["name"]), []), feature["point"])
        if not here:
            absent.setdefault((feature["name"], feature["operator"]), feature)
        elif not any(feature["operator"] in station["operators"] for station in here):
            nearest = min(here, key=lambda s: distance_km((s["lat"], s["lon"]), feature["point"]))
            joined[nearest["id"]].add(feature["operator"])
    return joined, [absent[key] for key in sorted(absent)]


def run_by_others(binding: dict, jr_qids: set[str]) -> bool:
    operators = {wikidata.qid(uri) for uri in (wikidata.value(binding, "runBy") or "").split("|") if uri}
    return bool(operators) and not operators & jr_qids


def look_up(absent: list[dict], jr_qids: set[str], request=request_json) -> list[dict]:
    labels = sorted({transfers.base_name(feature["name"]) + SUFFIX for feature in absent})
    bindings = []
    for start in range(0, len(labels), BATCH):
        bindings += wikidata.run_query(wikidata.labelled_query(labels[start : start + BATCH]), request)
    candidates = located(
        [
            wikidata.parse_station(binding, "")
            for binding in bindings
            if not run_by_others(binding, jr_qids) and wikidata.value(binding, "nameJa")
        ]
    )
    found: dict[str, dict] = {}
    for feature in absent:
        here = near(candidates.get(transfers.base_name(feature["name"]), []), feature["point"])
        if not here:
            continue
        station = min(here, key=lambda s: distance_km((s["lat"], s["lon"]), feature["point"]))
        incoming = {**station, "operators": [feature["operator"]]}
        previous = found.get(station["id"])
        found[station["id"]] = wikidata.merge_station(previous, incoming) if previous else incoming
    return [found[key] for key in sorted(found, key=wikidata.sort_key)]


def add(stations: list[dict], features: list[dict], jr_qids: set[str], request=request_json) -> list[dict]:
    joined, absent = split(features, stations)
    known = {station["id"] for station in stations}
    extra = [station for station in look_up(absent, jr_qids, request) if station["id"] not in known] if absent else []
    known |= {station["id"] for station in extra}
    updated = [
        {**station, "operators": sorted(set(station["operators"]) | joined.get(station["id"], set()))}
        for station in stations
    ]
    added = [wikidata.with_parent(station, known) for station in extra]
    return sorted(updated + added, key=lambda station: wikidata.sort_key(station["id"]))

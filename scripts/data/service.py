from collections import defaultdict

import transfers
from geo import distance_km
from wikidata import qid, run_query, value
from wikidata_lines import STATION_BATCH, station_values

PASSENGER = "passenger"
FREIGHT = "freight"
BRT = "brt"
GOODS_STATION = "Q55493"
BUS_STOP = "Q953806"
FREIGHT_COMPANY = "日本貨物鉄道"
LISTED_KM = 0.5
IN_SERVICE = ("open", "suspended")


def listed(station: dict, by_name: dict[str, list[tuple[float, float]]]) -> bool:
    here = (station["lat"], station["lon"])
    return any(
        distance_km(here, point) <= LISTED_KM for point in by_name.get(transfers.match_name(station["name_ja"]), [])
    )


def unlisted(stations: list[dict], features: list[dict]) -> list[str]:
    by_name: dict[str, list[tuple[float, float]]] = defaultdict(list)
    for feature in features:
        by_name[transfers.match_name(feature["name"])].append(feature["point"])
    return [s["id"] for s in stations if s["status"] in IN_SERVICE and s["lat"] is not None and not listed(s, by_name)]


def kinds_query(stations: list[str]) -> str:
    return f"""SELECT ?s (MAX(?isGoods) AS ?goods) (MAX(?isBus) AS ?bus) (MAX(?isFreight) AS ?freight) WHERE {{
  {station_values(stations)}
  OPTIONAL {{ ?s wdt:P31 wd:{GOODS_STATION} . BIND(1 AS ?isGoods) }}
  OPTIONAL {{ ?s wdt:P31 wd:{BUS_STOP} . BIND(1 AS ?isBus) }}
  OPTIONAL {{ ?s wdt:P137 ?company . ?company rdfs:label "{FREIGHT_COMPANY}"@ja . BIND(1 AS ?isFreight) }}
}}
GROUP BY ?s"""


def kind_of(binding: dict) -> str:
    if value(binding, "goods") or value(binding, "freight"):
        return FREIGHT
    if value(binding, "bus"):
        return BRT
    return PASSENGER


def fetch_kinds(stations: list[str], request) -> dict[str, str]:
    kinds: dict[str, str] = {}
    for start in range(0, len(stations), STATION_BATCH):
        for binding in run_query(kinds_query(stations[start : start + STATION_BATCH]), request):
            kinds[qid(binding["s"]["value"])] = kind_of(binding)
    return kinds


def mark(stations: list[dict], features: list[dict], request) -> list[dict]:
    asked = unlisted(stations, features) if features else []
    kinds = fetch_kinds(asked, request) if asked else {}
    return [{**s, "service": kinds.get(s["id"], PASSENGER)} for s in stations]


def is_passenger(station: dict) -> bool:
    return station.get("service", PASSENGER) == PASSENGER

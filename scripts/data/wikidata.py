import urllib.parse
from dataclasses import dataclass

import transfers
from web import request_json

SPARQL_URL = "https://query.wikidata.org/sparql"
ENTITY_PREFIX = "http://www.wikidata.org/entity/"
FILE_PATH_MARKER = "/Special:FilePath/"
RAILWAY_STATION = "Q55488"
PARENT_BATCH = 100
IN_SERVICE = ("open", "suspended")
OWN_FIELDS = ("id", "name_ja", "name_en", "status", "use_state", "use_state_name", "operators", "part_of")
STATE_STATUS = {
    "Q11639308": "closed",
    "Q63065035": "closed",
    "Q104664889": "closed",
    "Q122081374": "closed",
    "Q30108381": "closed",
    "Q111802839": "suspended",
    "Q55653430": "suspended",
    "Q55570340": "suspended",
    "Q811683": "planned",
    "Q12377751": "planned",
}


@dataclass(frozen=True)
class Operator:
    id: str
    name_ja: str
    name_en: str


OPERATORS = [
    Operator("jr-hokkaido", "北海道旅客鉄道", "JR Hokkaido"),
    Operator("jr-east", "東日本旅客鉄道", "JR East"),
    Operator("jr-central", "東海旅客鉄道", "JR Central"),
    Operator("jr-west", "西日本旅客鉄道", "JR West"),
    Operator("jr-shikoku", "四国旅客鉄道", "JR Shikoku"),
    Operator("jr-kyushu", "九州旅客鉄道", "JR Kyushu"),
]


def operators_query(operators: list[Operator]) -> str:
    labels = " ".join(f'"{operator.name_ja}"@ja' for operator in operators)
    return f"""SELECT ?op ?label WHERE {{
  VALUES ?label {{ {labels} }}
  ?op rdfs:label ?label .
  FILTER EXISTS {{ ?station wdt:P137 ?op . }}
}}"""


def current(statement: str) -> str:
    return (
        f"{statement} wikibase:rank {statement}Rank .\n"
        f"  FILTER({statement}Rank != wikibase:DeprecatedRank)\n"
        f"  FILTER NOT EXISTS {{ {statement} pq:P582 {statement}End . FILTER({statement}End <= NOW()) }}"
    )


STATION_FIELDS = """(SAMPLE(?ja) AS ?nameJa) (SAMPLE(?en) AS ?nameEn) (SAMPLE(?kana) AS ?nameKana)
  (SAMPLE(?coord) AS ?location) (MIN(?opened) AS ?openedOn) (SAMPLE(?closed) AS ?closedOn) (SAMPLE(?image) AS ?photo)
  (SAMPLE(?commons) AS ?commonsCategory)
  (GROUP_CONCAT(DISTINCT ?part; separator="|") AS ?partOf) (SAMPLE(?state) AS ?useState)
  (SAMPLE(?stateName) AS ?useStateName)"""

STATION_DETAILS = """  OPTIONAL { ?s rdfs:label ?ja . FILTER(LANG(?ja) = "ja") }
  OPTIONAL { ?s rdfs:label ?en . FILTER(LANG(?en) = "en") }
  OPTIONAL { ?s wdt:P1814 ?kana }
  OPTIONAL { ?s wdt:P625 ?coord }
  OPTIONAL { ?s wdt:P1619 ?opened }
  OPTIONAL { ?s wdt:P3999|wdt:P576 ?closed }
  OPTIONAL { ?s wdt:P18 ?image }
  OPTIONAL { ?s wdt:P373 ?commons }
  OPTIONAL { ?s wdt:P361 ?part }
  OPTIONAL {
    ?s p:P5817 ?stateStatement .
    ?stateStatement ps:P5817 ?state ; a wikibase:BestRank .
    CURRENT_STATE
    OPTIONAL { ?state rdfs:label ?stateName . FILTER(LANG(?stateName) = "en") }
  }""".replace("CURRENT_STATE", current("?stateStatement"))


def stations_query(operator_qid: str) -> str:
    return f"""SELECT ?s {STATION_FIELDS}
WHERE {{
  ?s p:P137 ?operatorStatement ;
     wdt:P31/wdt:P279* wd:{RAILWAY_STATION} .
  ?operatorStatement ps:P137 wd:{operator_qid} .
  {current("?operatorStatement")}
{STATION_DETAILS}
}}
GROUP BY ?s"""


def labelled_query(labels: list[str]) -> str:
    values = " ".join(f'"{label}"@ja' for label in labels)
    return f"""SELECT ?s {STATION_FIELDS} (GROUP_CONCAT(DISTINCT ?op; separator="|") AS ?runBy)
WHERE {{
  VALUES ?name {{ {values} }}
  ?s rdfs:label ?name ;
     wdt:P31/wdt:P279* wd:{RAILWAY_STATION} .
  OPTIONAL {{
    ?s p:P137 ?operatorStatement .
    ?operatorStatement ps:P137 ?op .
    {current("?operatorStatement")}
  }}
{STATION_DETAILS}
}}
GROUP BY ?s"""


def parents_query(qids: list[str]) -> str:
    values = " ".join(f"wd:{identifier}" for identifier in qids)
    return f"""SELECT ?s {STATION_FIELDS}
WHERE {{
  VALUES ?s {{ {values} }}
  ?s wdt:P31/wdt:P279* wd:{RAILWAY_STATION} .
{STATION_DETAILS}
}}
GROUP BY ?s"""


def run_query(query: str, request=request_json) -> list[dict]:
    payload = request(SPARQL_URL, {"query": query, "format": "json"})
    return payload["results"]["bindings"]


def value(binding: dict, key: str) -> str | None:
    cell = binding.get(key)
    if cell is None or cell.get("value", "") == "":
        return None
    return cell["value"]


def qid(uri: str) -> str:
    return uri.removeprefix(ENTITY_PREFIX)


def parse_point(text: str | None) -> tuple[float | None, float | None]:
    if not text or not text.startswith("Point("):
        return None, None
    lon, lat = text.removeprefix("Point(").removesuffix(")").split()
    return round(float(lat), 6), round(float(lon), 6)


def parse_date(text: str | None) -> str | None:
    if not text or len(text) < 10 or text.startswith("-"):
        return None
    return text[:10]


def photo_file(url: str | None) -> str | None:
    if not url or FILE_PATH_MARKER not in url:
        return None
    return urllib.parse.unquote(url.split(FILE_PATH_MARKER, 1)[1])


def resolve_operators(bindings: list[dict], operators: list[Operator]) -> dict[str, str]:
    found: dict[str, set[str]] = {operator.name_ja: set() for operator in operators}
    for binding in bindings:
        found.setdefault(value(binding, "label") or "", set()).add(qid(binding["op"]["value"]))
    resolved = {}
    for operator in operators:
        matches = sorted(found[operator.name_ja])
        if len(matches) != 1:
            raise ValueError(f"{operator.id}: expected one Wikidata item labelled {operator.name_ja}, got {matches}")
        resolved[operator.id] = matches[0]
    return resolved


def status(closed_on: str | None, use_state: str | None) -> str:
    if closed_on:
        return "closed"
    return STATE_STATUS.get(use_state or "", "open")


def display_name(label: str | None) -> str | None:
    if not label:
        return label
    return transfers.QUALIFIER.sub("", label) or label


def parse_station(binding: dict, operator_id: str) -> dict:
    lat, lon = parse_point(value(binding, "location"))
    use_state = qid(value(binding, "useState") or "") or None
    return {
        "id": qid(binding["s"]["value"]),
        "name_ja": display_name(value(binding, "nameJa")),
        "name_kana": value(binding, "nameKana"),
        "name_en": display_name(value(binding, "nameEn")),
        "lat": lat,
        "lon": lon,
        "opened_on": parse_date(value(binding, "openedOn")),
        "status": status(value(binding, "closedOn"), use_state),
        "photo": photo_file(value(binding, "photo")),
        "commons_category": value(binding, "commonsCategory"),
        "part_of": sorted(qid(part) for part in (value(binding, "partOf") or "").split("|") if part),
        "use_state": use_state,
        "use_state_name": value(binding, "useStateName"),
        "operators": [operator_id],
    }


def merge_station(existing: dict, incoming: dict) -> dict:
    merged = {key: existing[key] if existing[key] is not None else incoming[key] for key in existing}
    merged["operators"] = sorted(set(existing["operators"]) | set(incoming["operators"]))
    merged["part_of"] = sorted(set(existing["part_of"]) | set(incoming["part_of"]))
    return merged


def with_parent(station: dict, known: set[str]) -> dict:
    parents = [part for part in station.pop("part_of") if part in known and part != station["id"]]
    return {**station, "parent_id": parents[0] if parents else None}


def gather(per_operator: dict[str, list[dict]]) -> dict[str, dict]:
    stations: dict[str, dict] = {}
    for operator_id in sorted(per_operator):
        for binding in per_operator[operator_id]:
            station = parse_station(binding, operator_id)
            previous = stations.get(station["id"])
            stations[station["id"]] = merge_station(previous, station) if previous else station
    return stations


def same_station(part: dict, whole: dict) -> bool:
    name = transfers.match_name(whole["name_ja"])
    return bool(name) and transfers.match_name(part["name_ja"]) == name and part["status"] in IN_SERVICE


def filled_from(whole: dict, part: dict) -> dict:
    return {key: part[key] if whole[key] is None and key not in OWN_FIELDS else whole[key] for key in whole}


def as_parent(whole: dict, stations: dict[str, dict]) -> dict | None:
    parts = [stations[key] for key in sorted(stations, key=sort_key) if whole["id"] in stations[key]["part_of"]]
    parts = [part for part in parts if same_station(part, whole)]
    if not parts:
        return None
    for part in parts:
        whole = filled_from(whole, part)
    operators = sorted({operator for part in parts for operator in part["operators"]})
    return {**whole, "operators": operators, "part_of": []}


def fetch_parents(stations: dict[str, dict], request=request_json) -> list[dict]:
    wanted = sorted({part for s in stations.values() for part in s["part_of"] if part not in stations}, key=sort_key)
    bindings = []
    for start in range(0, len(wanted), PARENT_BATCH):
        bindings += run_query(parents_query(wanted[start : start + PARENT_BATCH]), request)
    found = (as_parent(parse_station(binding, ""), stations) for binding in bindings)
    return [parent for parent in found if parent]


def collect_stations(per_operator: dict[str, list[dict]], request=request_json) -> list[dict]:
    stations = gather(per_operator)
    stations |= {parent["id"]: parent for parent in fetch_parents(stations, request)}
    known = set(stations)
    return [with_parent(stations[key], known) for key in sorted(stations, key=sort_key)]


def sort_key(identifier: str) -> tuple[int, str]:
    digits = identifier.removeprefix("Q")
    return (int(digits), identifier) if digits.isdigit() else (0, identifier)


def fetch(request=request_json, operators: list[Operator] = OPERATORS) -> tuple[list[dict], list[dict]]:
    qids = resolve_operators(run_query(operators_query(operators), request), operators)
    per_operator = {operator_id: run_query(stations_query(qids[operator_id]), request) for operator_id in qids}
    operator_rows = [
        {"id": op.id, "qid": qids[op.id], "name_ja": op.name_ja, "name_en": op.name_en, "is_jr": 1} for op in operators
    ]
    return operator_rows, collect_stations(per_operator, request)

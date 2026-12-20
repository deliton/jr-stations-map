import re

from wikidata import qid, run_query, sort_key, value
from wikidata_lines import STATION_BATCH, station_values

PREFECTURE = re.compile(r"^.{1,3}[都道府県]$")
LEVELS = ("a1", "a2", "a3")


def label_block(level: str) -> str:
    return (
        f'OPTIONAL {{ ?{level} rdfs:label ?{level}Ja . FILTER(LANG(?{level}Ja) = "ja") }}\n'
        f'  OPTIONAL {{ ?{level} rdfs:label ?{level}En . FILTER(LANG(?{level}En) = "en") }}'
    )


def admin_query(stations: list[str]) -> str:
    return f"""SELECT ?s ?a1 ?a1Ja ?a1En ?a2 ?a2Ja ?a2En ?a3 ?a3Ja ?a3En WHERE {{
  {station_values(stations)}
  ?s wdt:P131 ?a1 .
  {label_block("a1")}
  OPTIONAL {{
    ?a1 wdt:P131 ?a2 .
    {label_block("a2")}
    OPTIONAL {{
      ?a2 wdt:P131 ?a3 .
      {label_block("a3")}
    }}
  }}
}}"""


def parse_admin(bindings: list[dict], known: set[str]) -> list[dict]:
    rows = {}
    for binding in bindings:
        station = qid(binding["s"]["value"])
        if station not in known:
            continue
        row = {"station": station}
        for level in LEVELS:
            row[f"{level}_ja"] = value(binding, f"{level}Ja")
            row[f"{level}_en"] = value(binding, f"{level}En")
        key = (station, *(row[f"{level}_ja"] or "" for level in LEVELS))
        rows[key] = row
    return [rows[key] for key in sorted(rows)]


def fetch(known: set[str], request) -> list[dict]:
    ordered = sorted(known, key=sort_key)
    rows: list[dict] = []
    for start in range(0, len(ordered), STATION_BATCH):
        rows += parse_admin(run_query(admin_query(ordered[start : start + STATION_BATCH]), request), known)
    return rows


def place(row: dict) -> dict:
    names = [(row[f"{level}_ja"], row[f"{level}_en"]) for level in LEVELS]
    prefecture = next(((ja, en) for ja, en in names if ja and PREFECTURE.match(ja)), (None, None))
    first, second = names[0], names[1]
    if first[0] == prefecture[0]:
        city = (None, None)
    elif (first[0] or "").endswith("区") and (second[0] or "").endswith("市"):
        city = (second[0] + first[0], ", ".join(part for part in (first[1], second[1]) if part) or None)
    else:
        city = first
    return {"prefecture_ja": prefecture[0], "prefecture_en": prefecture[1], "city_ja": city[0], "city_en": city[1]}


def by_station(rows: list[dict]) -> dict[str, dict]:
    result: dict[str, dict] = {}
    for row in rows:
        found = place(row)
        best = result.get(row["station"])
        if best is None or sum(v is not None for v in found.values()) > sum(v is not None for v in best.values()):
            result[row["station"]] = found
    return result

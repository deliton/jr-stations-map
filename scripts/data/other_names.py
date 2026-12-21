import re
import unicodedata
from collections.abc import Iterable

from wikidata import qid, run_query, value

QUERY = """SELECT ?line ?ja ?en ?op ?opJa ?opEn (GROUP_CONCAT(DISTINCT ?alt; separator="|") AS ?alts) WHERE {
  ?line wdt:P31/wdt:P279* wd:Q728937; wdt:P17 wd:Q17; wdt:P137 ?op.
  OPTIONAL { ?line rdfs:label ?ja. FILTER(LANG(?ja) = "ja") }
  OPTIONAL { ?line rdfs:label ?en. FILTER(LANG(?en) = "en") }
  OPTIONAL { ?line skos:altLabel ?alt. FILTER(LANG(?alt) = "ja") }
  OPTIONAL { ?op rdfs:label ?opJa. FILTER(LANG(?opJa) = "ja") }
  OPTIONAL { ?op rdfs:label ?opEn. FILTER(LANG(?opEn) = "en") }
}
GROUP BY ?line ?ja ?en ?op ?opJa ?opEn"""
NUMBER_IN_FRONT = re.compile(r"^\d+号線[(（](.+)[)）]$")
NUMBER_PREFIX = re.compile(r"^\d+号線(?=.)")
PUBLIC_BODIES = ("都", "道", "府", "県", "市")
MAIN_LINE = "本線"


def normalized(text: str | None) -> str:
    return unicodedata.normalize("NFKC", text or "").replace(" ", "")


def clean(name: str) -> str:
    text = normalized(name)
    found = NUMBER_IN_FRONT.match(text)
    return found.group(1) if found else NUMBER_PREFIX.sub("", text)


def parse(bindings: list[dict]) -> list[dict]:
    return [
        {
            "qid": qid(binding["line"]["value"]),
            "name_ja": value(binding, "ja"),
            "name_en": value(binding, "en"),
            "alt_ja": [alt for alt in (value(binding, "alts") or "").split("|") if alt],
            "operator_ja": value(binding, "opJa"),
            "operator_en": value(binding, "opEn"),
        }
        for binding in bindings
    ]


def fetch(request) -> list[dict]:
    return parse(run_query(QUERY, request))


def runs(operator: str, item: dict) -> bool:
    label = normalized(item["operator_ja"])
    return bool(label) and label.startswith(normalized(operator))


def score(item: dict, name: str) -> int | None:
    label = normalized(item["name_ja"])
    alternatives = [normalized(alt) for alt in item["alt_ja"]]
    main = name.removesuffix("線") + MAIN_LINE if name.endswith("線") and not name.endswith(MAIN_LINE) else None
    tests = (
        label == name,
        name in alternatives,
        label.endswith(name),
        any(alt.endswith(name) for alt in alternatives),
        bool(main) and label.endswith(main),
    )
    return next((rank for rank, passed in enumerate(tests) if passed), None)


def best(pool: Iterable[dict], name: str) -> dict | None:
    ranked: dict[str, tuple[int, int, dict]] = {}
    for item in pool:
        rank = score(item, name)
        if rank is not None and item["qid"] not in ranked:
            ranked[item["qid"]] = (rank, len(normalized(item["name_ja"])), item)
    if not ranked:
        return None
    top = min(entry[:2] for entry in ranked.values())
    winners = [entry[2] for entry in ranked.values() if entry[:2] == top]
    return winners[0] if len(winners) == 1 else None


def find(operator: str, line: str, items: list[dict]) -> dict | None:
    name = clean(line)
    own = [item for item in items if runs(operator, item)]
    if any(score(item, name) is not None for item in own):
        return best(own, name)
    return best(items, name)


def operator_names(operator: str, item: dict | None) -> tuple[str, str | None]:
    if item is None or not runs(operator, item):
        return normalized(operator), None
    if normalized(operator).endswith(PUBLIC_BODIES):
        return item["operator_ja"], item["operator_en"]
    return normalized(operator), item["operator_en"]


def named_row(row: dict, items: list[dict]) -> dict:
    item = find(row["operator_ja"], row["line_ja"], items)
    operator_ja, operator_en = operator_names(row["operator_ja"], item)
    return {
        "station": row["station"],
        "operator_ja": operator_ja,
        "operator_en": operator_en,
        "line_ja": item["name_ja"] if item and item["name_ja"] else clean(row["line_ja"]),
        "line_en": item["name_en"] if item else None,
        "line_qid": item["qid"] if item else None,
    }


def named(rows: list[dict], items: list[dict]) -> list[dict]:
    result: dict[tuple[str, str], dict] = {}
    for row in rows:
        entry = named_row(row, items)
        result.setdefault((entry["station"], entry["line_qid"] or entry["line_ja"]), entry)
    return sorted(result.values(), key=lambda entry: (entry["station"], entry["operator_ja"], entry["line_ja"]))

from wikidata import photo_file, qid, run_query, sort_key, value

BATCH = 300
CATEGORY = "Category:"


def commons_query(items: list[str]) -> str:
    values = " ".join(f"wd:{item}" for item in items)
    return f"""SELECT ?item (SAMPLE(?image) AS ?photo) (SAMPLE(?commons) AS ?commonsCategory)
  (SAMPLE(?name) AS ?commonsPage)
WHERE {{
  VALUES ?item {{ {values} }}
  OPTIONAL {{ ?item wdt:P18 ?image }}
  OPTIONAL {{ ?item wdt:P373 ?commons }}
  OPTIONAL {{
    ?page schema:about ?item ;
          schema:isPartOf <https://commons.wikimedia.org/> ;
          schema:name ?name .
  }}
}}
GROUP BY ?item"""


def category(binding: dict) -> str | None:
    named, page = value(binding, "commonsCategory"), value(binding, "commonsPage") or ""
    return named or (page.removeprefix(CATEGORY) if page.startswith(CATEGORY) else None)


def fetch(items: set[str], request) -> dict[str, dict]:
    ordered = sorted(items, key=sort_key)
    found: dict[str, dict] = {}
    for start in range(0, len(ordered), BATCH):
        for binding in run_query(commons_query(ordered[start : start + BATCH]), request):
            found[qid(binding["item"]["value"])] = {
                "photo": photo_file(value(binding, "photo")),
                "commons_category": category(binding),
            }
    return found


def lacking(place: dict) -> bool:
    return bool(place["qid"]) and not (place.get("photo") and place.get("commons_category"))


def filled(places: list[dict], request) -> list[dict]:
    found = fetch({place["qid"] for place in places if lacking(place)}, request)
    result = []
    for place in places:
        item = found.get(place["qid"]) or {}
        own = {field: place.get(field) or item.get(field) for field in ("photo", "commons_category")}
        result.append(place | own)
    return result

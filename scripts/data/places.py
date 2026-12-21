import admin
import commons
import nearby
from web import request_json
from wikidata import parse_point, photo_file, qid, run_query, sort_key, value

CATEGORIES = {
    "temple": ("Buddhist temple",),
    "shrine": ("Shinto shrine",),
    "castle": ("Japanese castle",),
    "garden": ("Japanese garden",),
    "view": ("observation tower", "observation deck"),
    "museum": ("museum",),
    "food": ("restaurant", "marketplace"),
}
WORLD_HERITAGE = "World Heritage Site"
JAPAN = "Q17"
YEAR_PRECISION = 9


class PlacesError(RuntimeError):
    pass


def classes_query(labels: list[str]) -> str:
    values = " ".join(f'"{label}"@en' for label in labels)
    return f"""SELECT ?class ?name ?links WHERE {{
  VALUES ?classLabel {{ {values} }}
  ?class rdfs:label ?classLabel ;
         wdt:P279 ?parent ;
         wikibase:sitelinks ?links .
  BIND(STR(?classLabel) AS ?name)
}}"""


def resolve_classes(bindings: list[dict], labels: list[str]) -> dict[str, str]:
    best: dict[str, tuple[int, str]] = {}
    for binding in bindings:
        name, links = value(binding, "name") or "", int(value(binding, "links") or 0)
        candidate = (links, qid(binding["class"]["value"]))
        if name not in best or candidate[0] > best[name][0]:
            best[name] = candidate
    missing = [label for label in labels if label not in best]
    if missing:
        raise PlacesError(f"no Wikidata class labelled {missing}")
    return {label: best[label][1] for label in labels}


def places_query(roots: list[str], heritage: str) -> str:
    values = " ".join(f"wd:{root}" for root in roots)
    return f"""SELECT ?p (SAMPLE(?ja) AS ?nameJa) (SAMPLE(?en) AS ?nameEn) (SAMPLE(?formal) AS ?formalJa)
  (SAMPLE(?descJa) AS ?summaryJa) (SAMPLE(?descEn) AS ?summaryEn) (SAMPLE(?coord) AS ?location)
  (MIN(?year) AS ?founded) (MAX(?height) AS ?heightM) (SAMPLE(?image) AS ?photo)
  (MAX(?links) AS ?sitelinks) (COUNT(?world) AS ?worldHeritage)
WHERE {{
  hint:Query hint:optimizer "None" .
  VALUES ?root {{ {values} }}
  ?class wdt:P279* ?root .
  ?p wdt:P31 ?class ;
     wdt:P17 wd:{JAPAN} ;
     wdt:P625 ?coord ;
     wikibase:sitelinks ?links .
  ?article schema:about ?p ;
           schema:isPartOf <https://ja.wikipedia.org/> .
  ?p rdfs:label ?ja . FILTER(LANG(?ja) = "ja")
  FILTER NOT EXISTS {{ ?p wdt:P576|wdt:P3999 ?gone }}
  OPTIONAL {{ ?p rdfs:label ?en . FILTER(LANG(?en) = "en") }}
  OPTIONAL {{ ?p wdt:P1448 ?formal . FILTER(LANG(?formal) = "ja") }}
  OPTIONAL {{ ?p schema:description ?descJa . FILTER(LANG(?descJa) = "ja") }}
  OPTIONAL {{ ?p schema:description ?descEn . FILTER(LANG(?descEn) = "en") }}
  OPTIONAL {{
    ?p p:P571/psv:P571 ?inception .
    ?inception wikibase:timeValue ?time ; wikibase:timePrecision ?precision .
    FILTER(?precision >= {YEAR_PRECISION} && YEAR(?time) > 0)
    BIND(YEAR(?time) AS ?year)
  }}
  OPTIONAL {{ ?p p:P2048/psn:P2048/wikibase:quantityAmount ?height }}
  OPTIONAL {{ ?p wdt:P18 ?image }}
  OPTIONAL {{ ?p wdt:P1435|wdt:P361/wdt:P1435 ?world . FILTER(?world = wd:{heritage}) }}
}}
GROUP BY ?p"""


def number(binding: dict, key: str) -> float | None:
    text = value(binding, key)
    return float(text) if text is not None else None


def parse_place(binding: dict, category: str) -> dict:
    lat, lon = parse_point(value(binding, "location"))
    founded, height = number(binding, "founded"), number(binding, "heightM")
    name_ja, formal = value(binding, "nameJa"), value(binding, "formalJa")
    return {
        "id": qid(binding["p"]["value"]),
        "category": category,
        "name_ja": name_ja,
        "name_en": value(binding, "nameEn"),
        "name_formal_ja": formal if formal != name_ja else None,
        "lat": lat,
        "lon": lon,
        "founded": str(int(founded)) if founded is not None else None,
        "height_m": round(height, 1) if height is not None else None,
        "heritage": "world_heritage" if number(binding, "worldHeritage") else None,
        "summary_ja": value(binding, "summaryJa"),
        "summary_en": value(binding, "summaryEn"),
        "photo": photo_file(value(binding, "photo")),
        "sitelinks": int(number(binding, "sitelinks") or 0),
    }


def category_places(category: str, roots: list[str], heritage: str, request) -> list[dict]:
    found = [parse_place(binding, category) for binding in run_query(places_query(roots, heritage), request)]
    found = [place for place in found if place["lat"] is not None]
    if not found:
        raise PlacesError(f"Wikidata answered no {category} places")
    return found


def fetch(request=request_json) -> list[dict]:
    labels = sorted({label for names in CATEGORIES.values() for label in (*names, WORLD_HERITAGE)})
    classes = resolve_classes(run_query(classes_query(labels), request), labels)
    found: dict[str, dict] = {}
    for category, names in CATEGORIES.items():
        roots = [classes[name] for name in names]
        for place in category_places(category, roots, classes[WORLD_HERITAGE], request):
            found.setdefault(place["id"], place)
    return [found[key] for key in sorted(found, key=sort_key)]


def with_city(places: list[dict], request=request_json) -> list[dict]:
    cities = admin.by_station(admin.fetch({place["id"] for place in places}, request))
    empty = {"city_ja": None, "city_en": None}
    result = []
    for place in places:
        found = cities.get(place["id"], empty)
        result.append({**place, "city_ja": found["city_ja"], "city_en": found["city_en"]})
    return result


def kept(place: dict) -> dict:
    return {key: item for key, item in place.items() if key not in ("photo", "sitelinks")}


def collect(shown: list[dict], lines: list[dict], request=request_json) -> dict[str, list[dict]]:
    candidates = fetch(request)
    links = nearby.link(shown, lines, candidates)
    linked = {row["place_id"] for row in links}
    places = with_city([place for place in candidates if place["id"] in linked], request)
    found = commons.fetch_photos([place["photo"] for place in places if place["photo"]], request=request)
    photos = [
        {**found[place["photo"]], "owner_id": place["id"], "position": 0} for place in places if place["photo"] in found
    ]
    return {"places": [kept(place) for place in places], "place_photos": photos, "station_places": links}

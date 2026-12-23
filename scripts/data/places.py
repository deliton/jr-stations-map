import admin
import gallery
import nearby
import osm
import photo_rules
import place_commons
import place_rules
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
EXCLUDED = {"food": ("inn", "restaurant chain")}
HERITAGE = {
    "world_heritage": ("World Heritage Site", "part of UNESCO World Heritage Site"),
    "national_treasure": ("National Treasure of Japan",),
}
GROUPINGS = ("religious school", "decad")
STRUCTURES = "group of structures or buildings"
JAPAN = "Q17"
LABELS = sorted(
    {label for names in (*CATEGORIES.values(), *EXCLUDED.values(), *HERITAGE.values()) for label in names}
    | {*GROUPINGS, STRUCTURES}
)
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


def heritage_filter(variable: str, own: list[str], through_part: list[str]) -> str:
    marks = ", ".join(f"wd:{item}" for item in own)
    pattern = f"{{ ?p wdt:P1435 ?{variable} . FILTER(?{variable} IN ({marks})) }}"
    if through_part:
        sites = ", ".join(f"wd:{item}" for item in through_part)
        pattern += f" UNION {{ ?p wdt:P361/wdt:P1435 ?{variable} . FILTER(?{variable} IN ({sites})) }}"
    return f"OPTIONAL {{ {pattern} }}"


def excluded_filter(excluded: list[str]) -> str:
    if not excluded:
        return ""
    values = " ".join(f"wd:{item}" for item in excluded)
    return f"FILTER NOT EXISTS {{ VALUES ?excluded {{ {values} }} ?class wdt:P279* ?excluded }}"


def grouping_filter(groupings: list[str]) -> str:
    if not groupings:
        return ""
    values = ", ".join(f"wd:{item}" for item in groupings)
    return f"FILTER NOT EXISTS {{ ?p wdt:P31 ?grouping . FILTER(?grouping IN ({values})) }}"


def structure_parts(structures: str | None) -> str:
    if structures is None:
        return ""
    return f"OPTIONAL {{ ?p wdt:P31 wd:{structures} . {{ ?p wdt:P527 ?part }} UNION {{ ?part wdt:P361 ?p }} }}"


def places_query(
    roots: list[str], heritage: dict[str, list[str]], excluded: list[str], groups: dict | None = None
) -> str:
    values = " ".join(f"wd:{root}" for root in roots)
    groups = groups or {}
    return f"""SELECT ?p (SAMPLE(?ja) AS ?nameJa) (SAMPLE(?en) AS ?nameEn) (SAMPLE(?formal) AS ?formalJa)
  (SAMPLE(?kana) AS ?nameKana) (SAMPLE(?descJa) AS ?summaryJa) (SAMPLE(?descEn) AS ?summaryEn)
  (SAMPLE(?coord) AS ?location) (SAMPLE(?site) AS ?website)
  (MIN(?year) AS ?founded) (MAX(?height) AS ?heightM) (SAMPLE(?image) AS ?photo) (SAMPLE(?commons) AS ?commonsCategory)
  (MAX(?links) AS ?sitelinks) (COUNT(?world) AS ?worldHeritage) (COUNT(?treasure) AS ?nationalTreasure)
  (GROUP_CONCAT(DISTINCT STRAFTER(STR(?part), "entity/"); separator=" ") AS ?parts)
WHERE {{
  hint:Query hint:optimizer "None" .
  VALUES ?root {{ {values} }}
  ?class wdt:P279* ?root .
  {excluded_filter(excluded)}
  ?p wdt:P31 ?class ;
     wdt:P17 wd:{JAPAN} ;
     wdt:P625 ?coord ;
     wikibase:sitelinks ?links .
  ?article schema:about ?p ;
           schema:isPartOf <https://ja.wikipedia.org/> .
  ?p rdfs:label ?ja . FILTER(LANG(?ja) = "ja")
  FILTER NOT EXISTS {{ ?p wdt:P576|wdt:P3999 ?gone }}
  {grouping_filter(groups.get("groupings", []))}
  OPTIONAL {{ ?p rdfs:label ?en . FILTER(LANG(?en) = "en") }}
  OPTIONAL {{ ?p wdt:P1448 ?formal . FILTER(LANG(?formal) = "ja") }}
  OPTIONAL {{ ?p wdt:P1814 ?kana }}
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
  OPTIONAL {{ ?p wdt:P373 ?commons }}
  OPTIONAL {{ ?p wdt:P856 ?site }}
  {structure_parts(groups.get("structures"))}
  {heritage_filter("world", heritage["world_heritage"], heritage["world_heritage"][:1])}
  {heritage_filter("treasure", heritage["national_treasure"], [])}
}}
GROUP BY ?p"""


def number(binding: dict, key: str) -> float | None:
    text = value(binding, key)
    return float(text) if text is not None else None


def heritage_mark(binding: dict) -> str | None:
    if number(binding, "worldHeritage"):
        return "world_heritage"
    if number(binding, "nationalTreasure"):
        return "national_treasure"
    return None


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
        "name_kana": value(binding, "nameKana"),
        "lat": lat,
        "lon": lon,
        "founded": str(int(founded)) if founded is not None else None,
        "founded_source": None,
        "height_m": round(height, 1) if height is not None else None,
        "heritage": heritage_mark(binding),
        "summary_ja": value(binding, "summaryJa"),
        "summary_en": value(binding, "summaryEn"),
        "photo": photo_file(value(binding, "photo")),
        "commons_category": value(binding, "commonsCategory"),
        "sitelinks": int(number(binding, "sitelinks") or 0),
        "website": osm.web_address(value(binding, "website")),
        "parts": (value(binding, "parts") or "").split(),
        "source": "wikidata",
        "osm_id": None,
        "qid": qid(binding["p"]["value"]),
    }


def groups_of(classes: dict[str, str]) -> dict:
    return {"groupings": [classes[name] for name in GROUPINGS], "structures": classes[STRUCTURES]}


def category_places(category: str, classes: dict[str, str], heritage: dict[str, list[str]], request) -> list[dict]:
    roots = [classes[name] for name in CATEGORIES[category]]
    excluded = [classes[name] for name in EXCLUDED.get(category, ())]
    query = places_query(roots, heritage, excluded, groups_of(classes))
    found = [parse_place(binding, category) for binding in run_query(query, request)]
    found = [place for place in found if place["lat"] is not None]
    if not found:
        raise PlacesError(f"Wikidata answered no {category} places")
    return found


def fetch(request=request_json) -> list[dict]:
    classes = resolve_classes(run_query(classes_query(LABELS), request), LABELS)
    heritage = {mark: [classes[name] for name in names] for mark, names in HERITAGE.items()}
    found: dict[str, dict] = {}
    for category in CATEGORIES:
        for place in category_places(category, classes, heritage, request):
            found.setdefault(place["id"], place)
    return [found[key] for key in sorted(found, key=sort_key) if not set(found[key]["parts"]) & found.keys()]


def with_city(places: list[dict], request=request_json) -> list[dict]:
    cities = admin.by_station(admin.fetch({place["qid"] for place in places if place["qid"]}, request))
    empty = {"city_ja": None, "city_en": None}
    result = []
    for place in places:
        found = cities.get(place["qid"], empty)
        result.append({**place, "city_ja": found["city_ja"], "city_en": found["city_en"]})
    return result


def kept(place: dict) -> dict:
    return {key: item for key, item in place.items() if key not in ("photo", "commons_category", "sitelinks", "parts")}


def candidates_of(request, osm_request) -> list[dict]:
    found = place_rules.apply(fetch(request), place_rules.load())
    return found + osm.places(found, osm_request)


def collect(shown: list[dict], lines: list[dict], request=None, previous: list[dict] = ()) -> dict[str, list[dict]]:
    wikidata_request = request or request_json
    candidates = candidates_of(wikidata_request, request)
    links = nearby.link(shown, lines, candidates)
    linked = {row["place_id"] for row in links}
    places = with_city([place for place in candidates if place["id"] in linked], wikidata_request)
    pictured = photo_rules.apply(place_commons.filled(places, wikidata_request), photo_rules.load())
    photos = gallery.collect(pictured, gallery.PLACE, request, previous)
    return {"places": [kept(place) for place in places], "place_photos": photos, "station_places": links}

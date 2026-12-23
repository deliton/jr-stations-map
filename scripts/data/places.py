from collections.abc import Callable, Iterable
from typing import NamedTuple

import coast
import ferries
import gallery
import nearby
import osm
import outings
import photo_rules
import place_english
import place_rules
import wikipedia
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
EXCLUDED = {"food": ("inn", "restaurant chain")} | outings.EXCLUDED
KINDS = CATEGORIES | outings.CATEGORIES
HERITAGE = {
    "world_heritage": ("World Heritage Site", "part of UNESCO World Heritage Site"),
    "national_treasure": ("National Treasure of Japan",),
}
GROUPINGS = ("religious school", "decad")
STRUCTURES = "group of structures or buildings"
JAPAN = "Q17"
LABELS = sorted(
    {label for names in (*KINDS.values(), *EXCLUDED.values(), *HERITAGE.values()) for label in names}
    | {*GROUPINGS, STRUCTURES}
)
YEAR_PRECISION = 9
IN_WIKIPEDIA = """?article schema:about ?p ;
           schema:isPartOf <https://ja.wikipedia.org/> ;
           schema:name ?title ."""
DESIGNATED = "FILTER EXISTS { ?p wdt:P1435 ?designation }"
OFFICIAL_SITE_ONLY = """FILTER EXISTS { ?p wdt:P856 ?official }
  FILTER NOT EXISTS { ?article schema:about ?p ; schema:isPartOf <https://ja.wikipedia.org/> }"""
INTERNAL = ("photo", "commons_category", "sitelinks", "parts", "article", "tier", "close_only")


NO_CITY = {"prefecture_ja": None, "prefecture_en": None, "city_ja": None, "city_en": None}
Cities = Callable[[dict[str, tuple[float, float]]], dict[str, dict]]


class Areas(NamedTuple):
    land: Callable[[], Iterable[bytes]] | None
    cities: Cities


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
    roots: list[str],
    heritage: dict[str, list[str]],
    excluded: list[str],
    groups: dict | None = None,
    bar: str = IN_WIKIPEDIA,
) -> str:
    values = " ".join(f"wd:{root}" for root in roots)
    groups = groups or {}
    return f"""SELECT ?p (SAMPLE(?ja) AS ?nameJa) (SAMPLE(?en) AS ?nameEn) (SAMPLE(?formal) AS ?formalJa)
  (SAMPLE(?kana) AS ?nameKana) (SAMPLE(?descJa) AS ?summaryJa) (SAMPLE(?descEn) AS ?summaryEn)
  (SAMPLE(?coord) AS ?location) (SAMPLE(?site) AS ?website)
  (MIN(?year) AS ?founded) (MAX(?height) AS ?heightM) (SAMPLE(?image) AS ?photo) (SAMPLE(?commons) AS ?commonsCategory)
  (MAX(?links) AS ?sitelinks) (COUNT(?world) AS ?worldHeritage) (COUNT(?treasure) AS ?nationalTreasure)
  (GROUP_CONCAT(DISTINCT STRAFTER(STR(?part), "entity/"); separator=" ") AS ?parts)
  (SAMPLE(?title) AS ?articleTitle)
WHERE {{
  hint:Query hint:optimizer "None" .
  VALUES ?root {{ {values} }}
  ?class wdt:P279* ?root .
  {excluded_filter(excluded)}
  ?p wdt:P31 ?class ;
     wdt:P17 wd:{JAPAN} ;
     wdt:P625 ?coord ;
     wikibase:sitelinks ?links .
  {bar}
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


def parse_place(binding: dict, category: str, tier: int = 0) -> dict:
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
        "article": value(binding, "articleTitle"),
        "tier": tier,
        "source": "wikidata",
        "osm_id": None,
        "qid": qid(binding["p"]["value"]),
    }


def groups_of(classes: dict[str, str]) -> dict:
    return {"groupings": [classes[name] for name in GROUPINGS], "structures": classes[STRUCTURES]}


def bar_of(category: str, tier: int) -> str:
    if tier == outings.LAST_RESORT:
        return OFFICIAL_SITE_ONLY
    return f"{IN_WIKIPEDIA}\n  {DESIGNATED}" if category in outings.DESIGNATED else IN_WIKIPEDIA


def category_places(category: str, tier: int, marks: dict, request) -> list[dict]:
    classes, heritage = marks["classes"], marks["heritage"]
    roots = [classes[name] for name in KINDS[category]]
    excluded = [classes[name] for name in EXCLUDED.get(category, ())]
    query = places_query(roots, heritage, excluded, groups_of(classes), bar_of(category, tier))
    found = [parse_place(binding, category, tier) for binding in run_query(query, request)]
    found = [place for place in found if place["lat"] is not None]
    if not found:
        raise PlacesError(f"Wikidata answered no {category} places")
    return found


def rounds() -> list[tuple[str, int]]:
    return [
        *((category, 0) for category in CATEGORIES),
        *((category, outings.NEARBY_KIND) for category in outings.CATEGORIES),
        (outings.SMALL_MUSEUM, outings.LAST_RESORT),
    ]


def fetch(request=request_json) -> list[dict]:
    classes = resolve_classes(run_query(classes_query(LABELS), request), LABELS)
    marks = {
        "classes": classes,
        "heritage": {mark: [classes[name] for name in names] for mark, names in HERITAGE.items()},
    }
    found: dict[str, dict] = {}
    for category, tier in rounds():
        for place in category_places(category, tier, marks, request):
            found.setdefault(place["id"], place)
    return [found[key] for key in sorted(found, key=sort_key) if not holds_another(found[key], found)]


def holds_another(place: dict, found: dict[str, dict]) -> bool:
    return any(part in found and found[part]["tier"] <= place["tier"] for part in place["parts"])


def with_city(places: list[dict], cities: Cities | None = None) -> list[dict]:
    points = {place["id"]: (place["lat"], place["lon"]) for place in places}
    found = cities(points) if cities else {}
    result = []
    for place in places:
        city = found.get(place["id"], NO_CITY)
        placed = place | {"city_ja": city["city_ja"], "city_en": city["city_en"]}
        result.append(placed | {"summary_en": place_english.summary(placed, city["prefecture_en"])})
    return result


def kept(place: dict) -> dict:
    return {key: item for key, item in place.items() if key not in INTERNAL}


def outings_near(found: list[dict], shown: list[dict], known: list[dict], request) -> list[dict]:
    taken = {place["qid"] for place in known if not place.get("close_only")}
    more = [place for place in found if place["tier"] and place["id"] not in taken]
    near = nearby.in_reach([*shown, *ferries.landings(ferries.load())], more, known)
    articles = wikipedia.articles({place["article"] for place in near if place["article"]}, request)
    return outings.checked(near, articles, [place for place in known if place["category"] == "castle"])


def verified(found: list[dict], rules: dict[str, dict], request) -> list[dict]:
    titles = {place["article"] for place in found if place["article"] and outings.needs_article(place)}
    articles = wikipedia.articles(titles, request)
    return outings.known(found, articles, frozenset(rules["still_open"]))


def candidates_of(shown: list[dict], request=None) -> list[dict]:
    rules = place_rules.load()
    fixes, left_out = rules["corrections"], rules["left_out"]
    found = place_rules.apply([place for place in fetch(request or request_json) if place["id"] not in left_out], fixes)
    known = verified([place for place in found if place["tier"] == 0], rules, request)
    mapped = [place for place in osm.places(known, request) if not {place["id"], place["qid"]} & set(left_out)]
    known += outings.known(place_rules.apply(mapped, fixes), {}, frozenset(rules["still_open"]))
    return place_rules.named(known + outings_near(found, shown, known, request), place_rules.names())


def collect(
    shown: list[dict], lines: list[dict], request=None, previous: list[dict] = (), areas: Areas | None = None
) -> dict[str, list[dict]]:
    candidates = candidates_of(shown, request)
    over_water = (
        coast.over_water(nearby.new_walks(shown, candidates), areas.land()) if areas and areas.land else frozenset()
    )
    links = nearby.link(shown, lines, candidates, over_water, ferries.load())
    linked = {row["place_id"] for row in links}
    places = with_city([place for place in candidates if place["id"] in linked], areas.cities if areas else None)
    pictured = photo_rules.apply(places, photo_rules.load())
    photos = gallery.collect(pictured, gallery.PLACE, request, previous)
    return {"places": [kept(place) for place in places], "place_photos": photos, "station_places": links}

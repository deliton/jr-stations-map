import http.client
import math
import re
import sys
import time
from collections import Counter, defaultdict

from geo import distance_km
from web import request_json

OVERPASS_URLS = ("https://overpass-api.de/api/interpreter", "https://overpass.kumi.systems/api/interpreter")
OVERPASS_TIMEOUT = 300
ROUND_WAITS = (60.0, 180.0)
pause = time.sleep
LICENSE = "ODbL-1.0"
SOURCE = "openstreetmap"
AREA = 'area["ISO3166-1"="JP"][admin_level=2]->.japan;'
REGIONS = (
    (41.3, 139.3, 45.7, 146.0),
    (36.8, 139.0, 41.6, 142.2),
    (34.8, 138.0, 37.2, 141.0),
    (34.5, 135.4, 38.6, 139.0),
    (33.4, 134.2, 36.0, 136.9),
    (32.6, 130.8, 35.7, 134.9),
    (30.9, 128.5, 34.8, 132.1),
    (24.0, 122.9, 30.9, 131.4),
    (24.0, 139.0, 34.8, 142.5),
)
SELECTORS = {
    "view": (
        'nwr["tourism"="viewpoint"]["name"](area.japan);',
        'nwr["man_made"="tower"]["tower:type"="observation"]["name"](area.japan);',
    ),
    "food": (
        'nwr["amenity"~"^(marketplace|food_court)$"]["name"](area.japan);',
        'nwr["amenity"~"^(restaurant|cafe|fast_food|ice_cream)$"]["name"]["wikidata"](area.japan);',
    ),
}
GENERIC_NAMES = frozenset(
    {"展望台", "展望所", "展望広場", "見晴台", "見晴らし台", "viewpoint", "view point", "フードコート", "food court"}
)
VIEW_WORDS = re.compile(
    r"展望|見晴|眺望|眺め|パノラマ|タワー|スカイ|望楼|ビュー|view|tower|sky|observ|deck", re.IGNORECASE
)
FOOD_WORDS = re.compile(
    r"市場|朝市|夜市|マルシェ|横丁|横町|小路|屋台|食堂|フード|グルメ|ラーメン|らーめん|拉麺|market|food|gourmet|ramen",
    re.IGNORECASE,
)
NOT_A_VIEW = re.compile(r"火の見")
WHOLESALE = re.compile(r"卸|家畜|木材|市場部|即売|直売|販売所|青果|水産棟")
UNNAMED = re.compile(r"^(第?[0-9０-９]*(展望|見晴|眺望)(デッキ|台|所|広場|台広場)?)$|[PS]A(展望|$)")
DECK_WORDS = re.compile(r"展望室|展望台|展望デッキ|展望所|\s")
RESTAURANTS = frozenset({"restaurant", "cafe", "fast_food", "ice_cream"})
SAME_PLACE_M = 150
WEB = re.compile(r"^https?://\S+$")
QID = re.compile(r"^Q[1-9][0-9]*$")
COMMONS_FILE = "File:"
CELL_DEG = 0.01


class OsmError(RuntimeError):
    pass


def overpass_query(category: str, box: tuple[float, float, float, float]) -> str:
    bounds = "(" + ",".join(str(edge) for edge in box) + ");"
    body = "\n  ".join(selector.replace("(area.japan);", "(area.japan)" + bounds) for selector in SELECTORS[category])
    return f"[out:json][timeout:{OVERPASS_TIMEOUT}];\n{AREA}\n(\n  {body}\n);\nout center tags;"


def web_address(text: str | None) -> str | None:
    if not text:
        return None
    first = text.split(";")[0].strip()
    return first if WEB.match(first) else None


def point(element: dict) -> tuple[float | None, float | None]:
    centre = element.get("center", element)
    lat, lon = centre.get("lat"), centre.get("lon")
    if lat is None or lon is None:
        return None, None
    return round(float(lat), 6), round(float(lon), 6)


def height(tags: dict) -> float | None:
    text = (tags.get("height") or "").removesuffix("m").strip()
    try:
        return round(float(text), 1)
    except ValueError:
        return None


def photo(tags: dict) -> str | None:
    file = tags.get("wikimedia_commons") or ""
    return file.removeprefix(COMMONS_FILE) if file.startswith(COMMONS_FILE) else None


def generic(name: str) -> bool:
    return name.strip().lower() in GENERIC_NAMES


def only_when_close(name: str, category: str) -> bool:
    return category == "food" or bool(UNNAMED.search(name.strip()))


def worth_a_view(tags: dict, name: str) -> bool:
    if NOT_A_VIEW.search(name):
        return False
    if tags.get("wikidata") or tags.get("tower:type") == "observation":
        return True
    return bool(VIEW_WORDS.search(name))


def worth_a_meal(tags: dict, name: str) -> bool:
    if tags.get("brand") or tags.get("brand:wikidata"):
        return False
    if tags.get("amenity") in RESTAURANTS:
        return True
    return bool(FOOD_WORDS.search(name)) and not WHOLESALE.search(name)


def worth_a_visit(tags: dict, name: str | None, category: str) -> bool:
    if not name or generic(name):
        return False
    return worth_a_view(tags, name) if category == "view" else worth_a_meal(tags, name)


def parse_element(element: dict, category: str) -> dict | None:
    tags = element.get("tags", {})
    name = tags.get("name:ja") or tags.get("name")
    lat, lon = point(element)
    if not worth_a_visit(tags, name, category) or lat is None:
        return None
    reference = f"{element['type']}/{element['id']}"
    wikidata = tags.get("wikidata")
    return {
        "id": f"osm:{reference}",
        "category": category,
        "name_ja": name,
        "name_en": tags.get("name:en"),
        "name_kana": tags.get("name:ja-Hira") or tags.get("name:ja_kana"),
        "name_formal_ja": None,
        "lat": lat,
        "lon": lon,
        "founded": None,
        "founded_source": None,
        "height_m": height(tags) if category == "view" else None,
        "heritage": None,
        "summary_ja": None,
        "summary_en": None,
        "photo": photo(tags),
        "sitelinks": 0,
        "website": web_address(tags.get("website") or tags.get("contact:website") or tags.get("url")),
        "parts": [],
        "article": None,
        "tier": 0,
        "close_only": only_when_close(name, category),
        "source": SOURCE,
        "osm_id": reference,
        "qid": wikidata if wikidata and QID.match(wikidata) else None,
    }


def without_chains(found: list[dict]) -> list[dict]:
    uses = Counter(place["qid"] for place in found if place["qid"])
    return [place for place in found if not place["qid"] or uses[place["qid"]] == 1]


def runtime_error(payload: dict) -> str | None:
    remark = payload.get("remark") or ""
    return remark if "error" in remark.lower() else None


def ask_once(query: str, request, errors: list[str]) -> dict | None:
    for url in OVERPASS_URLS:
        try:
            payload = request(url, {"data": query})
        except (OSError, ValueError, http.client.HTTPException) as error:
            errors.append(f"{url}: {error}")
            continue
        problem = runtime_error(payload)
        if problem is None:
            return payload
        errors.append(f"{url}: {problem}")
    return None


def ask(category: str, box: tuple[float, float, float, float], request) -> dict:
    errors: list[str] = []
    query = overpass_query(category, box)
    for wait in (*ROUND_WAITS, None):
        payload = ask_once(query, request, errors)
        if payload is not None:
            return payload
        if wait is not None:
            pause(wait)
    raise OsmError(f"no Overpass server answered the {category} query for {box}: {'; '.join(errors)}")


def elements_of(category: str, request) -> list[dict]:
    found: dict[tuple, dict] = {}
    for box in REGIONS:
        for element in ask(category, box, request).get("elements", []):
            found.setdefault((element.get("type"), element.get("id")), element)
    return list(found.values())


def fetch_category(category: str, request) -> list[dict]:
    elements = elements_of(category, request)
    found = [parse_element(element, category) for element in elements]
    found = without_chains([place for place in found if place is not None])
    print(f"OpenStreetMap {category}: {len(elements)} objects, {len(found)} kept", file=sys.stderr, flush=True)
    if not found:
        raise OsmError(f"OpenStreetMap answered no {category} places")
    return found


def same_place(place: dict, other: dict) -> bool:
    if place["category"] != other["category"]:
        return False
    if distance_km((place["lat"], place["lon"]), (other["lat"], other["lon"])) * 1000 > SAME_PLACE_M:
        return False
    first, second = core_name(place["name_ja"]), core_name(other["name_ja"])
    return first in second or second in first


def core_name(name: str) -> str:
    return DECK_WORDS.sub("", name) or name


def cell(place: dict) -> tuple[int, int]:
    return math.floor(place["lat"] / CELL_DEG), math.floor(place["lon"] / CELL_DEG)


def neighbours(cells: dict, place: dict) -> list[dict]:
    row, col = cell(place)
    return [other for dr in (-1, 0, 1) for dc in (-1, 0, 1) for other in cells.get((row + dr, col + dc), ())]


def element_order(place: dict) -> tuple[str, int]:
    kind, number = place["osm_id"].split("/")
    return kind, int(number)


def merge(wikidata_places: list[dict], found: list[dict]) -> list[dict]:
    qids = {place["id"] for place in wikidata_places}
    cells: dict[tuple[int, int], list[dict]] = defaultdict(list)
    for place in wikidata_places:
        cells[cell(place)].append(place)
    result = []
    for place in sorted(found, key=element_order):
        if place["qid"] in qids or any(same_place(place, other) for other in neighbours(cells, place)):
            continue
        cells[cell(place)].append(place)
        result.append(place)
    return result


def overpass_request(url: str, data: dict[str, str] | None = None) -> dict:
    return request_json(url, data, attempts=2, timeout=OVERPASS_TIMEOUT + 60)


def places(wikidata_places: list[dict], request=None) -> list[dict]:
    found = [place for category in SELECTORS for place in fetch_category(category, request or overpass_request)]
    return merge(wikidata_places, found)

import urllib.parse

from places import LABELS
from wikidata import ENTITY_PREFIX

CLASS_QIDS = {label: f"Q{9000 + index}" for index, label in enumerate(LABELS)}


def entity(identifier: str) -> dict:
    return {"value": ENTITY_PREFIX + identifier}


def place(identifier: str, name_ja: str, point: tuple[float, float], **fields: str) -> dict:
    binding = {
        "p": entity(identifier),
        "nameJa": {"value": name_ja},
        "location": {"value": f"Point({point[1]} {point[0]})"},
        "sitelinks": {"value": fields.pop("sitelinks", "1")},
        "worldHeritage": {"value": fields.pop("heritage", "0")},
    }
    return binding | {key: {"value": text} for key, text in fields.items()}


TOJI = place(
    "Q70001",
    "東寺",
    (34.980556, 135.747778),
    nameEn="Tō-ji",
    formalJa="教王護国寺",
    nameKana="とうじ",
    summaryJa="京都市南区にある東寺真言宗の総本山",
    summaryEn="Buddhist temple in Kyoto",
    founded="796",
    website="https://toji.or.jp/",
    photo="http://commons.wikimedia.org/wiki/Special:FilePath/To-ji%20pagoda.jpg",
    sitelinks="40",
    heritage="1",
    nationalTreasure="1",
)
KYOTO_TOWER = place(
    "Q70002", "京都タワー", (34.9875, 135.759444), nameEn="Kyoto Tower", heightM="131.0", sitelinks="30"
)
FAR_TEMPLE = place("Q70003", "遠寺", (34.996, 135.651), sitelinks="20", nationalTreasure="1")
SMALL_SHRINE = place("Q70004", "小社", (34.991, 135.701), sitelinks="2")
HOKKAIDO = place("Q70005", "北の館", (43.06, 141.35), sitelinks="50")
SAME_NAME = place("Q70006", "同名寺", (34.9855, 135.7585), formalJa="同名寺", sitelinks="1")
NO_COORDINATES = {"p": entity("Q70007"), "nameJa": {"value": "場所不明"}, "sitelinks": {"value": "3"}}
TEMPLE_GROUP = place("Q70008", "東寺周辺の建造物", (34.9806, 135.7478), parts="Q70001 Q99999", sitelinks="30")
BUILDINGS_ALONE = place("Q70009", "単独の社殿群", (34.9856, 135.7589), parts="Q99998", sitelinks="1")

ONSEN = place(
    "Q70010", "山崎温泉 (京都府)", (34.9735, 135.7588), articleTitle="山崎温泉 (京都府)", sitelinks="1", founded="1990"
)
CLOSED_PARK = place("Q70011", "閉園ランド", (34.9736, 135.7588), articleTitle="閉園ランド", sitelinks="1")

PLACES = {
    "onsen": [ONSEN],
    "amusement park": [CLOSED_PARK],
    "Buddhist temple": [TOJI, FAR_TEMPLE, SAME_NAME, NO_COORDINATES, TEMPLE_GROUP, BUILDINGS_ALONE],
    "Shinto shrine": [SMALL_SHRINE],
    "observation tower": [KYOTO_TOWER],
    "museum": [TOJI, HOKKAIDO],
}

PLACE_ADMIN = {
    "s": entity("Q70001"),
    "a1Ja": {"value": "南区"},
    "a1En": {"value": "Minami-ku"},
    "a2Ja": {"value": "京都市"},
    "a2En": {"value": "Kyoto"},
    "a3Ja": {"value": "京都府"},
}


ARTICLES = {
    "山崎温泉 (京都府)": {
        "categories": [{"title": "Category:京都府の温泉"}],
        "extract": "山崎温泉（やまざきおんせん）は、京都府にある温泉。",
    },
    "閉園ランド": {"categories": [{"title": "Category:日本の遊園地 (閉園)"}], "extract": "閉園ランドは遊園地。"},
}


def wikipedia(url: str) -> dict:
    asked = urllib.parse.parse_qs(urllib.parse.urlparse(url).query)["titles"][0].split("|")
    return {"query": {"pages": [{"title": title} | ARTICLES.get(title, {"missing": True}) for title in asked]}}


def class_bindings() -> list[dict]:
    rows = [
        {"class": entity(q), "name": {"value": label}, "links": {"value": "100"}} for label, q in CLASS_QIDS.items()
    ]
    return rows + [{"class": entity("Q8999"), "name": {"value": "museum"}, "links": {"value": "3"}}]


def place_bindings(query: str) -> list[dict]:
    found = [binding for label, rows in PLACES.items() if f"wd:{CLASS_QIDS[label]} " in query for binding in rows]
    return found or [HOKKAIDO]


def answer(query: str) -> list[dict] | None:
    if "VALUES ?classLabel" in query:
        return class_bindings()
    if "hint:Query hint:optimizer" in query:
        return place_bindings(query)
    return None


RAMEN_ALLEY = {
    "type": "way",
    "id": 501,
    "center": {"lat": 34.98535, "lon": 135.75855},
    "tags": {
        "amenity": "food_court",
        "name": "京都拉麺小路",
        "name:en": "Kyoto Ramen Koji",
        "name:ja-Hira": "きょうとらーめんこうじ",
        "website": "https://www.kyoto-ramen-koji.com/",
    },
}
TOWER_DECK = {
    "type": "node",
    "id": 502,
    "lat": 34.98752,
    "lon": 135.75948,
    "tags": {"tourism": "viewpoint", "name": "京都タワー展望室"},
}
RIVER_VIEW = {
    "type": "node",
    "id": 503,
    "lat": 34.9862,
    "lon": 135.7601,
    "tags": {
        "tourism": "viewpoint",
        "name": "鴨川の眺め",
        "website": "not a web address",
        "wikimedia_commons": "Category:Kamo River",
    },
}
NAMELESS_VIEW = {"type": "node", "id": 504, "lat": 34.9861, "lon": 135.7590, "tags": {"tourism": "viewpoint"}}
PLAIN_VIEW = {
    "type": "node",
    "id": 505,
    "lat": 34.9861,
    "lon": 135.7590,
    "tags": {"tourism": "viewpoint", "name": "展望台"},
}
TOWER_ITEM = {
    "type": "node",
    "id": 506,
    "lat": 34.98751,
    "lon": 135.75944,
    "tags": {"man_made": "tower", "tower:type": "observation", "name": "Kyoto Tower", "wikidata": "Q70002"},
}

OSM = {"view": [TOWER_DECK, RIVER_VIEW, NAMELESS_VIEW, PLAIN_VIEW, TOWER_ITEM], "food": [RAMEN_ALLEY]}


def outside(url: str, data: dict[str, str] | None) -> dict:
    return overpass((data or {})["data"]) if "overpass" in url else wikipedia(url)


def overpass(query: str) -> dict:
    category = "food" if "food_court" in query else "view"
    return {"elements": OSM[category]}

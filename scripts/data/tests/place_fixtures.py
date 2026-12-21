from places import CATEGORIES, WORLD_HERITAGE
from wikidata import ENTITY_PREFIX

LABELS = sorted({label for names in CATEGORIES.values() for label in (*names, WORLD_HERITAGE)})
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
    summaryJa="京都市南区にある東寺真言宗の総本山",
    summaryEn="Buddhist temple in Kyoto",
    founded="796",
    photo="http://commons.wikimedia.org/wiki/Special:FilePath/To-ji%20pagoda.jpg",
    sitelinks="40",
    heritage="1",
)
KYOTO_TOWER = place(
    "Q70002", "京都タワー", (34.9875, 135.759444), nameEn="Kyoto Tower", heightM="131.0", sitelinks="30"
)
FAR_TEMPLE = place("Q70003", "遠寺", (34.996, 135.651), sitelinks="20")
SMALL_SHRINE = place("Q70004", "小社", (34.991, 135.701), sitelinks="2")
HOKKAIDO = place("Q70005", "北の館", (43.06, 141.35), sitelinks="50")
SAME_NAME = place("Q70006", "同名寺", (34.9855, 135.7585), formalJa="同名寺", sitelinks="1")
NO_COORDINATES = {"p": entity("Q70007"), "nameJa": {"value": "場所不明"}, "sitelinks": {"value": "3"}}

PLACES = {
    "Buddhist temple": [TOJI, FAR_TEMPLE, SAME_NAME, NO_COORDINATES],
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

import types

from wikidata import ENTITY_PREFIX, OPERATORS

from tests import place_fixtures

OPERATOR_QIDS = {operator.id: f"Q{100 + index}" for index, operator in enumerate(OPERATORS)}

KYOTO = {
    "s": {"value": ENTITY_PREFIX + "Q801551"},
    "nameJa": {"value": "京都駅"},
    "nameEn": {"value": "Kyōto Station"},
    "nameKana": {"value": "きょうとえき"},
    "location": {"value": "Point(135.758767 34.985458)"},
    "openedOn": {"value": "1877-02-06T00:00:00Z"},
    "photo": {"value": "http://commons.wikimedia.org/wiki/Special:FilePath/Kyoto%20Station.jpg"},
    "commonsCategory": {"value": "Kyōto Station"},
    "partOf": {"value": ENTITY_PREFIX + "Q801551|" + ENTITY_PREFIX + "Q5"},
}

KYOTO_CENTRAL = {
    "s": {"value": ENTITY_PREFIX + "Q801551"},
    "useState": {"value": ENTITY_PREFIX + "Q55654238"},
    "useStateName": {"value": "in use"},
    "nameJa": {"value": "京都駅"},
    "location": {"value": "Point(135.758767 34.985458)"},
}

OLD_STOP = {
    "s": {"value": ENTITY_PREFIX + "Q42"},
    "partOf": {"value": ENTITY_PREFIX + "Q801551"},
    "nameJa": {"value": "旧駅"},
    "closedOn": {"value": "1990-01-01T00:00:00Z"},
}


NISHI = {
    "s": {"value": ENTITY_PREFIX + "Q7"},
    "nameJa": {"value": "西駅"},
    "nameEn": {"value": "Nishi Station"},
    "location": {"value": "Point(135.70 34.99)"},
}

HIGASHI = {
    "s": {"value": ENTITY_PREFIX + "Q8"},
    "nameJa": {"value": "東駅"},
    "location": {"value": "Point(135.65 34.995)"},
}

HIKONE = {
    "s": {"value": ENTITY_PREFIX + "Q11"},
    "nameJa": {"value": "彦根駅"},
    "nameEn": {"value": "Hikone Station"},
    "location": {"value": "Point(136.2614 35.2716)"},
}

HIKONE_OHMI = {
    "s": {"value": ENTITY_PREFIX + "Q12"},
    "nameJa": {"value": "彦根駅"},
    "location": {"value": "Point(136.2615 35.2717)"},
    "runBy": {"value": ENTITY_PREFIX + "Q5000"},
}

FAR_HIKONE = {
    "s": {"value": ENTITY_PREFIX + "Q13"},
    "nameJa": {"value": "彦根駅"},
    "location": {"value": "Point(139.0 36.0)"},
}

EAST_SHINAGAWA = {
    "s": {"value": ENTITY_PREFIX + "Q20"},
    "nameJa": {"value": "JR東日本品川駅"},
    "nameEn": {"value": "JR East Shinagawa Station"},
    "location": {"value": "Point(139.7386 35.6285)"},
    "partOf": {"value": ENTITY_PREFIX + "Q30|" + ENTITY_PREFIX + "Q31"},
}

CENTRAL_SHINAGAWA = {
    "s": {"value": ENTITY_PREFIX + "Q21"},
    "nameJa": {"value": "JR東海品川駅"},
    "nameEn": {"value": "JR Central Shinagawa Station"},
    "location": {"value": "Point(139.7405 35.6276)"},
    "openedOn": {"value": "2003-10-01T00:00:00Z"},
    "photo": {"value": "http://commons.wikimedia.org/wiki/Special:FilePath/Shinagawa%20Shinkansen.jpg"},
    "partOf": {"value": ENTITY_PREFIX + "Q30"},
}

SHINAGAWA = {
    "s": {"value": ENTITY_PREFIX + "Q30"},
    "nameJa": {"value": "品川駅"},
    "nameEn": {"value": "Shinagawa Station"},
    "nameKana": {"value": "しながわえき"},
    "location": {"value": "Point(139.7395 35.6284)"},
    "openedOn": {"value": "1872-06-12T00:00:00Z"},
    "partOf": {"value": ENTITY_PREFIX + "Q801551"},
}

TOKYO_HUBS = {
    "s": {"value": ENTITY_PREFIX + "Q31"},
    "nameJa": {"value": "東京ターミナル駅群"},
    "location": {"value": "Point(139.76 35.68)"},
}

CLOSED_PART = {
    "s": {"value": ENTITY_PREFIX + "Q22"},
    "nameJa": {"value": "JR東日本旧品川駅"},
    "closedOn": {"value": "1950-01-01T00:00:00Z"},
    "partOf": {"value": ENTITY_PREFIX + "Q32"},
}

OLD_SHINAGAWA = {
    "s": {"value": ENTITY_PREFIX + "Q32"},
    "nameJa": {"value": "旧品川駅"},
    "location": {"value": "Point(139.73 35.62)"},
}


def shinagawa_request(url: str, data: dict[str, str] | None = None) -> dict:
    query = (data or {})["query"]
    if "VALUES ?s" in query and "wdt:P1814" in query:
        return {"results": {"bindings": [SHINAGAWA, TOKYO_HUBS, OLD_SHINAGAWA]}}
    if f"wd:{OPERATOR_QIDS['jr-east']} " in query:
        return {"results": {"bindings": [EAST_SHINAGAWA, CLOSED_PART]}}
    if f"wd:{OPERATOR_QIDS['jr-central']} " in query:
        return {"results": {"bindings": [CENTRAL_SHINAGAWA]}}
    return fake_request(url, data)


JR_STATIONS = [
    {"operator": "jr-west", "shinkansen": False, "line": "東海道線", "name": "彦根", "point": (35.2716, 136.2614)},
    {"operator": "jr-west", "shinkansen": False, "line": "東海道線", "name": "西", "point": (34.99, 135.70)},
    {"operator": "jr-central", "shinkansen": False, "line": "東海道線", "name": "西", "point": (34.99, 135.70)},
]

LINE = "Q900"


def entity(identifier: str) -> dict:
    return {"value": ENTITY_PREFIX + identifier}


ADJACENCY = [
    {"s": entity("Q801551"), "adjacent": entity("Q7"), "line": entity(LINE)},
    {"s": entity("Q7"), "adjacent": entity("Q8")},
    {"s": entity("Q801551"), "adjacent": entity("Q8")},
    {"s": entity("Q801551"), "adjacent": entity("Q42")},
    {"s": entity("Q8"), "adjacent": entity("Q999")},
]

CODES = [
    {"s": entity("Q801551"), "code": {"value": "JR-A31"}},
    {"s": entity("Q801551"), "code": {"value": "キト"}},
    {"s": entity("Q7"), "code": {"value": "JR-A32"}, "line": entity(LINE), "codeOperator": entity("Q103")},
    {"s": entity("Q8"), "code": {"value": "JR-A 33"}},
    {"s": entity("Q8"), "code": {"value": "HGS"}},
    {"s": entity("Q8"), "code": {"value": " "}},
]

LINE_ITEM = {
    "line": entity(LINE),
    "nameJa": {"value": "山陽本線"},
    "nameEn": {"value": "San'yō Main Line"},
    "nameKana": {"value": "さんようほんせん"},
    "operators": {"value": ENTITY_PREFIX + "Q103|" + ENTITY_PREFIX + "Q55"},
    "color": {"value": "0072BC"},
    "types": {"value": ENTITY_PREFIX + "Q728937"},
}

SECTIONS = [
    {"operator": "jr-west", "shinkansen": False, "name": "山陽線", "points": [(135.7588, 34.9855), (135.70, 34.99)]},
    {"operator": "jr-west", "shinkansen": False, "name": "山陽線", "points": [(135.65, 34.995), (135.70, 34.99)]},
]


ADMIN = [
    {
        "s": entity("Q801551"),
        "a1": entity("Q1"),
        "a1Ja": {"value": "下京区"},
        "a1En": {"value": "Shimogyō-ku"},
        "a2Ja": {"value": "京都市"},
        "a2En": {"value": "Kyoto"},
        "a3Ja": {"value": "京都府"},
        "a3En": {"value": "Kyoto Prefecture"},
    },
    {"s": entity("Q7"), "a1Ja": {"value": "向日市"}, "a2Ja": {"value": "京都府"}},
    place_fixtures.PLACE_ADMIN,
]

AREAS = [
    {
        "station": "Q801551",
        "code": "26106",
        "prefecture_ja": "京都府",
        "municipality_ja": "京都市",
        "ward_ja": "下京区",
    },
    {"station": "Q7", "code": "26208", "prefecture_ja": "京都府", "municipality_ja": "向日市", "ward_ja": None},
]

AREA_NAMES = [
    {"code": {"value": "260002"}, "ja": {"value": "京都府"}, "en": {"value": "Kyoto Prefecture"}},
    {"code": {"value": "261009"}, "ja": {"value": "京都市"}, "en": {"value": "Kyoto"}},
    {"code": {"value": "261068"}, "ja": {"value": "下京区"}, "en": {"value": "Shimogyō-ku"}},
    {"code": {"value": "262081"}, "ja": {"value": "向日市"}},
]


def locate(points: dict) -> list[dict]:
    return [row for row in AREAS if row["station"] in points]


MAPS = types.SimpleNamespace(name="N03-2027", locate=locate, archives=lambda: iter(()))


OTHER_STATIONS = [
    {"operator": "近畿日本鉄道", "line": "京都線", "name": "京都", "point": (34.9850, 135.7590)},
    {"operator": "京都市", "line": "烏丸線", "name": "京都", "point": (34.9862, 135.7596)},
    {"operator": "京都市", "line": "烏丸線", "name": "京都", "point": (35.2, 135.7)},
    {"operator": "阪急電鉄", "line": "京都線", "name": "大宮", "point": (34.99, 135.70)},
]


def west_lines(query: str) -> list[dict]:
    if "p:P197" in query:
        return ADJACENCY
    if "p:P296" in query:
        return CODES
    return [{"s": entity(s), "line": entity(LINE)} for s in ("Q801551", "Q7", "Q8")]


def operator_bindings() -> list[dict]:
    return [
        {"op": {"value": ENTITY_PREFIX + OPERATOR_QIDS[operator.id]}, "label": {"value": operator.name_ja}}
        for operator in OPERATORS
    ]


def station_bindings(query: str) -> list[dict]:
    if f"wd:{OPERATOR_QIDS['jr-west']} " in query:
        return [KYOTO, OLD_STOP, NISHI, HIGASHI]
    if f"wd:{OPERATOR_QIDS['jr-central']} " in query:
        return [KYOTO_CENTRAL]
    return []


def commons_page() -> dict:
    return {
        "title": "File:Kyoto Station.jpg",
        "imageinfo": [
            {
                "thumburl": "https://upload.wikimedia.org/thumb/a/ab/Kyoto_Station.jpg/960px-Kyoto_Station.jpg",
                "width": 4000,
                "height": 3000,
                "descriptionurl": "https://commons.wikimedia.org/wiki/File:Kyoto_Station.jpg",
                "extmetadata": {
                    "Artist": {"value": '<a href="//commons.wikimedia.org/wiki/User:Example">Example Author</a>'},
                    "LicenseShortName": {"value": "CC BY-SA 4.0"},
                    "LicenseUrl": {"value": "https://creativecommons.org/licenses/by-sa/4.0"},
                    "ImageDescription": {"value": "<p>Kyoto Station at night</p>"},
                },
            }
        ],
    }


def commons_pages(titles: str) -> list[dict]:
    pages = [commons_page()]
    if "To-ji pagoda.jpg" in titles:
        pages.append(commons_page() | {"title": "File:To-ji pagoda.jpg"})
    return pages


def catalogue_line(qid: str, names: tuple[str, str], operator: tuple[str, str], alts: str = "") -> dict:
    return {
        "line": {"value": ENTITY_PREFIX + qid},
        "ja": {"value": names[0]},
        "en": {"value": names[1]},
        "opJa": {"value": operator[0]},
        "opEn": {"value": operator[1]},
        "alts": {"value": alts},
    }


OTHER_LINE_ITEMS = [
    catalogue_line("Q1057349", ("近鉄京都線", "Kintetsu Kyoto Line"), ("近畿日本鉄道", "Kintetsu Railway")),
    catalogue_line("Q762347", ("烏丸線", "Karasuma Line"), ("京都市交通局", "Kyoto Municipal Transportation Bureau")),
    catalogue_line("Q2053737", ("阪急京都本線", "Hankyu Kyoto Main Line"), ("阪急電鉄", "Hankyu Corporation")),
]


def extra_answer(query: str) -> list[dict] | None:
    if "wdt:P429" in query:
        return AREA_NAMES
    if "wd:Q55493" in query:
        return []
    if "wd:Q728937; wdt:P17" in query:
        return OTHER_LINE_ITEMS
    return None


def fake_request(url: str, data: dict[str, str] | None = None) -> dict:
    if "overpass" in url or "ja.wikipedia.org" in url:
        return place_fixtures.outside(url, data)
    if "commons" in url:
        return {
            "query": {
                "normalized": [{"from": "File:Kyoto Station.jpg", "to": "File:Kyoto Station.jpg"}],
                "pages": commons_pages((data or {}).get("titles", "")),
            }
        }
    query = (data or {})["query"]
    places = place_fixtures.answer(query)
    if places is not None:
        return {"results": {"bindings": places}}
    extra = extra_answer(query)
    if extra is not None:
        return {"results": {"bindings": extra}}
    if "VALUES ?name" in query:
        return {"results": {"bindings": [HIKONE, HIKONE_OHMI, FAR_HIKONE]}}
    if "VALUES ?label" in query:
        return {"results": {"bindings": operator_bindings()}}
    if "VALUES ?line" in query:
        return {"results": {"bindings": [LINE_ITEM]}}
    if "wdt:P131" in query:
        return {"results": {"bindings": ADMIN}}
    if "p:P197" in query or "p:P296" in query or "ps:P81 ?line" in query:
        return {"results": {"bindings": west_lines(query)}}
    return {"results": {"bindings": station_bindings(query)}}

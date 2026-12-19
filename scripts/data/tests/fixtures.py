from wikidata import ENTITY_PREFIX, OPERATORS

OPERATOR_QIDS = {operator.id: f"Q{100 + index}" for index, operator in enumerate(OPERATORS)}

KYOTO = {
    "s": {"value": ENTITY_PREFIX + "Q801551"},
    "nameJa": {"value": "京都駅"},
    "nameEn": {"value": "Kyōto Station"},
    "nameKana": {"value": "きょうとえき"},
    "location": {"value": "Point(135.758767 34.985458)"},
    "codes": {"value": "JR-A31|JR-E01"},
    "openedOn": {"value": "1877-02-06T00:00:00Z"},
    "photo": {"value": "http://commons.wikimedia.org/wiki/Special:FilePath/Kyoto%20Station.jpg"},
    "commonsCategory": {"value": "Kyōto Station"},
    "adjacentCount": {"value": "4"},
    "partOf": {"value": ENTITY_PREFIX + "Q801551|" + ENTITY_PREFIX + "Q5"},
}

KYOTO_CENTRAL = {
    "s": {"value": ENTITY_PREFIX + "Q801551"},
    "useState": {"value": ENTITY_PREFIX + "Q55654238"},
    "useStateName": {"value": "in use"},
    "nameJa": {"value": "京都駅"},
    "codes": {"value": "CA"},
    "location": {"value": "Point(135.758767 34.985458)"},
    "adjacentCount": {"value": "2"},
}

OLD_STOP = {
    "s": {"value": ENTITY_PREFIX + "Q42"},
    "partOf": {"value": ENTITY_PREFIX + "Q801551"},
    "nameJa": {"value": "旧駅"},
    "closedOn": {"value": "1990-01-01T00:00:00Z"},
    "codes": {"value": ""},
    "adjacentCount": {"value": "0"},
}


def operator_bindings() -> list[dict]:
    return [
        {"op": {"value": ENTITY_PREFIX + OPERATOR_QIDS[operator.id]}, "label": {"value": operator.name_ja}}
        for operator in OPERATORS
    ]


def station_bindings(query: str) -> list[dict]:
    if f"wd:{OPERATOR_QIDS['jr-west']} " in query:
        return [KYOTO, OLD_STOP]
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


def fake_request(url: str, data: dict[str, str] | None = None) -> dict:
    if "commons" in url:
        return {
            "query": {
                "normalized": [{"from": "File:Kyoto Station.jpg", "to": "File:Kyoto Station.jpg"}],
                "pages": [commons_page()],
            }
        }
    query = (data or {})["query"]
    if "VALUES ?label" in query:
        return {"results": {"bindings": operator_bindings()}}
    return {"results": {"bindings": station_bindings(query)}}

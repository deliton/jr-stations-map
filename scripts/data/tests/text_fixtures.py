import json
import urllib.parse

STATION_ARTICLE = """西駅（にしえき）は、架空県西市にある架空旅客鉄道の駅である。
駅の南に港があり、通勤客が多い。

== 歴史 ==
1888年（明治21年）11月1日：架空鉄道の駅として開業。
1906年（明治39年）
12月1日：鉄道国有法により国有化。
1950年（昭和30年）4月1日 - 駅舎を改築。
令和元年（2019年）5月1日：新しい駅ビルが完成。

=== 年表 ===
1972年（昭和47年）3月15日：新幹線の駅が開業。

== 駅周辺 ==
西城跡 - 駅の北にある城の跡。江戸時代に築かれた。
西港公園

== 脚注 ==
1888年（明治21年）1月1日：脚注の年は使わない。
"""

AREA_ARTICLE = """西市（にしし）は、架空県の市。

== 地理 ==
海に面している。

== 歴史 ==
1889年（明治22年）4月1日：町村制の施行により西町が成立。
1919年（大正8年）11月1日：市制を施行し西市となる。
"""

ENTITIES = {
    "Q7": {
        "sitelinks": {"jawiki": {"title": "西駅"}},
        "claims": {
            "P131": [
                {"rank": "deprecated", "mainsnak": {"datavalue": {"value": {"id": "Q90"}}}},
                {
                    "rank": "normal",
                    "mainsnak": {"datavalue": {"value": {"id": "Q91"}}},
                    "qualifiers": {"P582": [{}]},
                },
                {"rank": "normal", "mainsnak": {"datavalue": {"value": {"id": "Q92"}}}},
                {"rank": "normal", "mainsnak": {"datavalue": {"value": {"id": "Q93"}}}},
            ]
        },
    },
    "Q92": {"sitelinks": {}},
    "Q93": {"sitelinks": {"jawiki": {"title": "西市"}}},
    "Q8": {"sitelinks": {}},
}

PAGES = {
    "西駅": {
        "title": "西駅",
        "extract": STATION_ARTICLE,
        "revisions": [{"revid": 101, "timestamp": "2026-12-01T00:00:00Z"}],
    },
    "西市": {
        "title": "西市",
        "extract": AREA_ARTICLE,
        "revisions": [{"revid": 202, "timestamp": "2026-11-01T00:00:00Z"}],
    },
}


def fake_request(url: str) -> dict:
    query = dict(urllib.parse.parse_qsl(urllib.parse.urlsplit(url).query))
    if query["action"] == "wbgetentities":
        found = ENTITIES.get(query["ids"])
        return {"entities": {query["ids"]: found} if found else {}}
    page = PAGES.get(query["titles"])
    return {"query": {"pages": [page] if page else [{"title": query["titles"], "missing": True}]}}


STATIONS = [
    {"id": "Q7", "name_ja": "西駅", "status": "open", "parent_id": None, "lat": 34.0, "lon": 135.0},
    {"id": "Q8", "name_ja": "東駅", "status": "open", "parent_id": None, "lat": 34.1, "lon": 135.1},
    {"id": "Q9", "name_ja": "旧駅", "status": "closed", "parent_id": None, "lat": 34.2, "lon": 135.2},
]

REWRITE_REPLY = {
    "about": {
        "text": "架空鉄道の駅として1888年に開業した、港に近い駅です。",
        "quotes": ["西駅（にしえき）は、架空県西市にある架空旅客鉄道の駅である。"],
    },
    "timeline": [
        {
            "year": 1972,
            "text": "新幹線の駅が開業。",
            "quote": "1972年（昭和47年）3月15日：新幹線の駅が開業。",
            "source": "S1",
        },
        {
            "year": 1888,
            "text": "架空鉄道の駅として開業。",
            "quote": "1888年（明治21年）11月1日：架空鉄道の駅として開業。",
            "source": "S1",
        },
        {"year": 1906, "text": "国有化される。", "quote": "12月1日：鉄道国有法により国有化。", "source": "S1"},
        {"year": 1907, "text": "年を間違えた項目。", "quote": "12月1日：鉄道国有法により国有化。", "source": "S1"},
        {
            "year": 1919,
            "text": "西市が誕生。",
            "quote": "1919年（大正8年）11月1日：市制を施行し西市となる。",
            "source": "S2",
        },
        {"year": 1930, "text": "資料にない出来事。", "quote": "1930年：資料にない文。", "source": "S1"},
        {
            "year": 1888,
            "text": "存在しない資料。",
            "quote": "1888年（明治21年）11月1日：架空鉄道の駅として開業。",
            "source": "S9",
        },
    ],
    "places": [
        {
            "name": "西城跡",
            "text": "江戸時代の城の跡。",
            "quote": "西城跡 - 駅の北にある城の跡。江戸時代に築かれた。",
            "source": "S1",
        },
        {
            "name": "東城跡",
            "text": "名前が根拠にない。",
            "quote": "西城跡 - 駅の北にある城の跡。江戸時代に築かれた。",
            "source": "S1",
        },
    ],
    "glossary": [
        {
            "term": "鉄道国有法",
            "reading": "てつどうこくゆうほう",
            "text": "私鉄を国が買い取った法律。",
            "quote": "12月1日：鉄道国有法により国有化。",
            "source": "S1",
        },
        {
            "term": "町村制",
            "reading": "ちょうそんせい",
            "text": "町と村の制度。",
            "quote": "1919年（大正8年）11月1日：市制を施行し西市となる。",
            "source": "S2",
        },
    ],
}

TRANSLATE_REPLY = {
    "about": "A station near the harbour, opened in 1888 on the Kakū Railway.",
    "timeline": [
        "The Kakū Railway station opens.",
        "The station is nationalized.",
        "Nishi City is created.",
        "The Shinkansen station opens.",
    ],
    "places": [{"name": "Nishi Castle ruins", "text": "Ruins of an Edo-period castle."}],
    "glossary": [
        {"term": "Railway Nationalization Act", "text": "The law under which the state bought private railways."}
    ],
}


def write_replies(folder, qid: str = "Q7", translate: dict | None = None) -> None:
    folder.mkdir(parents=True, exist_ok=True)
    (folder / f"{qid}-ja.json").write_text(json.dumps(REWRITE_REPLY, ensure_ascii=False), encoding="utf-8")
    (folder / f"{qid}-en.json").write_text(
        json.dumps(translate or TRANSLATE_REPLY, ensure_ascii=False), encoding="utf-8"
    )

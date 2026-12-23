import json
import urllib.parse

STATION_ARTICLE = """西駅（にしえき）は、架空県西市にある架空旅客鉄道の駅である。
駅の南に港があり、通勤客が多い。

== 歴史 ==
1888年（明治21年）11月1日：架空鉄道の駅として開業。
1906年（明治39年）
12月1日：鉄道国有法により国有化。
1950年（昭和30年）4月1日 - 駅舎を改
築。
令和元年（2019年）5月1日：新しい駅ビルが完成。
2020年（令和2年）
3月末：東口に昇降機を設置。

=== 年表 ===
1972年（昭和47年）3月15日：新幹線の駅が開業。

== 駅周辺 ==
西城跡（にしじょうあと） - 駅の北にある城の跡。江戸時代に築かれた。
西港公園
複々線とは、線路が4本並ぶ区間のことである。

== 脚注 ==
1888年（明治21年）1月1日：脚注の年は使わない。
"""

AREA_ARTICLE = """西市（にしし）は、架空県の市。

== 地理 ==
海に面している。

== 歴史 ==
1889年（明治22年）4月1日：町村制の施行により西町が成立。
1919年（大正8年）11月1日：市制を施行し西市となる。
1950年（昭和25年）5月1日：市役所の新庁舎が完成。
1960年（昭和35年）：西駅前の西港で大きな祭りが始まる。
"""

WARD_ARTICLE = """西区（にしく）は、西市の区。

== 歴史 ==
1980年：区が置かれる。
"""


def located(*ids: str) -> dict:
    return {"P131": [{"rank": "normal", "mainsnak": {"datavalue": {"value": {"id": qid}}}} for qid in ids]}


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
    "Q93": {"sitelinks": {"jawiki": {"title": "西市"}}, "labels": {"ja": {"value": "西市"}, "en": {"value": "Nishi"}}},
    "Q94": {
        "sitelinks": {"jawiki": {"title": "西区"}},
        "claims": located("Q95", "Q93"),
        "labels": {"ja": {"value": "西区"}, "en": {"value": "Nishi Ward"}},
    },
    "Q95": {"sitelinks": {}},
    "Q96": {"sitelinks": {"jawiki": {"title": "西区"}}, "claims": located("Q92")},
    "Q8": {"sitelinks": {}},
    "Q12": {
        "sitelinks": {},
        "claims": {"P361": [{"rank": "normal", "mainsnak": {"datavalue": {"value": {"id": "Q7"}}}}]},
    },
    "Q13": {
        "sitelinks": {},
        "claims": {"P361": [{"rank": "normal", "mainsnak": {"datavalue": {"value": {"id": "Q93"}}}}]},
    },
    "Q10": {"sitelinks": {"jawiki": {"title": "南駅"}}, "claims": located("Q96")},
}


def page(title: str, text: str, revid: int) -> dict:
    return {"title": title, "extract": text, "revisions": [{"revid": revid, "timestamp": "2026-12-01T00:00:00Z"}]}


PAGES = {
    "西駅": page("西駅", STATION_ARTICLE, 101),
    "西市": page("西市", AREA_ARTICLE, 202),
    "西区": page("西区", WARD_ARTICLE, 303),
    "南駅": page("南駅", "南駅（みなみえき）は架空の駅である。", 404),
}


def fake_request(url: str) -> dict:
    query = dict(urllib.parse.parse_qsl(urllib.parse.urlsplit(url).query))
    if query["action"] == "wbgetentities":
        found = ENTITIES.get(query["ids"])
        return {"entities": {query["ids"]: found} if found else {}}
    found = PAGES.get(query["titles"])
    return {"query": {"pages": [found] if found else [{"title": query["titles"], "missing": True}]}}


STATIONS = [
    {"id": "Q7", "name_ja": "西駅", "name_en": "Nishi Station", "status": "open", "parent_id": None, "lat": 34.0},
    {"id": "Q8", "name_ja": "東駅", "name_en": "Higashi Station", "status": "open", "parent_id": None, "lat": 34.1},
    {"id": "Q9", "name_ja": "旧駅", "status": "closed", "parent_id": None, "lat": 34.2},
    {"id": "Q11", "name_ja": "東駅", "name_en": "Higashi Station (old)", "status": "closed", "lat": 34.3},
]

LINES = [{"name_ja": "西本線", "name_en": "Nishi Main Line"}]


def item(year: int | None, text: str, quote: str, source: str = "S1") -> dict:
    found = {"text": text, "quote": quote, "source": source}
    return found if year is None else {"year": year} | found


REWRITE_REPLY = {
    "about": {
        "text": "西駅は架空県西市にある架空旅客鉄道の駅である。",
        "quotes": ["西駅（にしえき）は、架空県西市にある架空旅客鉄道の駅である。"],
    },
    "timeline": [
        item(1972, "新幹線の駅が開業する。", "1972年（昭和47年）3月15日：新幹線の駅が開業。"),
        item(1888, "架空鉄道の駅として開業する。", "1888年（明治21年）11月1日：架空鉄道の駅として開業。"),
        item(1906, "鉄道国有法により国有化される。", "12月1日：鉄道国有法により国有化。"),
        item(1907, "年を間違えた項目。", "12月1日：鉄道国有法により国有化。"),
        item(1919, "西市となる。", "1919年（大正8年）11月1日：市制を施行し西市となる。", "S2"),
        item(1930, "資料にない出来事。", "1930年：資料にない文。"),
        item(1888, "存在しない資料。", "1888年（明治21年）11月1日：架空鉄道の駅として開業。", "S9"),
        item(1972, "高速の列車が毎時走る。", "1972年（昭和47年）3月15日：新幹線の駅が開業。"),
    ],
    "places": [
        {
            "name": "西城跡",
            "text": "江戸時代に築かれた城の跡である。",
            "quotes": ["西城跡（にしじょうあと） - 駅の北にある城の跡。江戸時代に築かれた。"],
            "source": "S1",
        },
        {"name": "西港公園", "text": "", "quotes": ["西港公園"], "source": "S1"},
        {"name": "東城跡", "text": "", "quotes": ["西城跡（にしじょうあと） - 駅の北にある城の跡。"], "source": "S1"},
        {
            "name": "西城跡",
            "text": "有名な観光地で人気が高い。",
            "quotes": ["駅の南に港があり、通勤客が多い。"],
            "source": "S1",
        },
    ],
    "glossary": [
        {
            "term": "複々線",
            "text": "線路が4本並ぶ区間のことである。",
            "quotes": ["複々線とは、線路が4本並ぶ区間のことである。"],
            "source": "S1",
        },
        {
            "term": "鉄道国有法",
            "text": "私鉄を国が買い取った法律である。",
            "quotes": ["12月1日：鉄道国有法により国有化。"],
            "source": "S1",
        },
        {
            "term": "町村制",
            "text": "町と村の制度。",
            "quotes": ["1919年（大正8年）11月1日：市制を施行し西市となる。"],
            "source": "S2",
        },
        {"term": "港", "text": "船の場所。", "quotes": [], "source": "S1"},
    ],
}

TOWN_REPLY = {
    "timeline": [
        item(1919, "市制を施行し西市となる。", "1919年（大正8年）11月1日：市制を施行し西市となる。", "S2"),
        item(1950, "市役所の新庁舎が完成する。", "1950年（昭和25年）5月1日：市役所の新庁舎が完成。", "S2"),
    ],
    "highlights": [
        {
            "text": "1950年に市役所の新庁舎が完成した。",
            "quotes": ["1950年（昭和25年）5月1日：市役所の新庁舎が完成。"],
            "source": "S2",
        },
        {
            "text": "1889年に西町が成立した。",
            "quotes": ["1889年（明治22年）4月1日：町村制の施行により西町が成立。"],
            "source": "S2",
        },
        {
            "text": "1960年に西港で大きな祭りが始まった。",
            "quotes": ["1960年（昭和35年）：西駅前の西港で大きな祭りが始まる。"],
            "source": "S2",
        },
        {"text": "有名な港町である。", "quotes": ["駅の南に港があり、通勤客が多い。"], "source": "S1"},
    ],
}

TRANSLATE_REPLY = {
    "about": "Nishi Station is a station of the Kakū Passenger Railway in Nishi, Kakū Prefecture.",
    "timeline": [
        "The station opens on the 架空鉄道.",
        "The station is nationalized under the Railway Nationalization Act.",
        "The Shinkansen station opens.",
    ],
    "places": [
        {"name": "Nishi Jōato", "text": "The ruins of a castle built in the Edo period."},
        {"name": "Nishikō Park", "text": ""},
    ],
    "glossary": [{"term": "quadruple track", "text": "A section where four tracks run side by side."}],
    "highlights": [],
    "romanized": [{"ja": "西城跡", "en": "Nishi Jōato"}, {"ja": "西港公園", "en": "Nishikō Kōen"}],
}

TOWN_TRANSLATE_REPLY = {
    "about": "",
    "timeline": ["The town becomes the city of 西市."],
    "places": [],
    "glossary": [],
    "highlights": [
        "The town of Nishi was formed in 1889.",
        "A big festival started at the harbor in front of Nishi Station in 1960.",
    ],
    "romanized": [],
}


def write_replies(folder, qid: str = "Q7", translate: dict | None = None, town: str = "Q93") -> None:
    folder.mkdir(parents=True, exist_ok=True)
    replies = {
        f"{qid}-ja": REWRITE_REPLY,
        f"{qid}-en": translate or TRANSLATE_REPLY,
        f"{town}-town-ja": TOWN_REPLY,
        f"{town}-town-en": TOWN_TRANSLATE_REPLY,
    }
    for name, reply in replies.items():
        (folder / f"{name}.json").write_text(json.dumps(reply, ensure_ascii=False), encoding="utf-8")


NOTICE = {
    "ja": "この文章はウィキペディア日本語版の記事をもとに、要約・再構成したものです（CC BY-SA 4.0）。",
    "en": "Summarized and rewritten from Japanese Wikipedia articles, translated from Japanese (CC BY-SA 4.0).",
}


def source(title: str, revision: int) -> dict:
    url = "https://ja.wikipedia.org/wiki/x" if revision == 7 else "https://ja.wikipedia.org/wiki/y"
    return {
        "id": "S1",
        "site": "ja.wikipedia.org",
        "title": title,
        "url": url,
        "revision": revision,
        "revision_time": "2026-11-20T07:14:12Z",
        "history_url": url.replace("/wiki/", "/w/index.php?title=") + "&action=history",
        "license": "CC BY-SA 4.0",
        "license_url": "https://creativecommons.org/licenses/by-sa/4.0/deed.ja",
        "sections": ["冒頭"],
        "chars": 100,
    }


def town_record(town_id: str) -> dict:
    return {
        "town_id": town_id,
        "name_ja": "西市",
        "name_en": "Nishi",
        "status": "ai",
        "notice": NOTICE,
        "sources": [source("西市", 7)],
        "timeline": [{"year": 1919, "ja": "西市となる。", "en": "Nishi becomes a city.", "quote": "", "source": "S1"}],
        "highlights": [{"ja": "祭りが始まった。", "en": None, "quotes": [], "source": "S1"}],
    }


def station_record(station_id: str, town: str | None) -> dict:
    return {
        "station_id": station_id,
        "name_ja": "京都駅",
        "town": town,
        "status": "ai",
        "notice": NOTICE,
        "sources": [source("京都駅", 42)],
        "about": {"ja": "京都駅は京都市にある駅である。", "en": "Kyōto Station is a station in Kyoto.", "quotes": []},
        "timeline": [
            {"year": 1877, "ja": "駅が開業する。", "en": "The station opens.", "quote": "", "source": "S1"},
            {"year": 1997, "ja": "現在の駅舎が完成する。", "en": None, "quote": "", "source": "S1"},
        ],
        "places": [],
        "glossary": [
            {
                "term_ja": "羅城門",
                "reading": "らじょうもん",
                "term_en": "Rajōmon",
                "ja": "平安京の南の門である。",
                "en": None,
                "quotes": [],
                "source": "S1",
            }
        ],
    }


def story() -> dict:
    terms = [
        {"term_ja": name, "reading": None, "term_en": None, "ja": "説明。", "en": None, "quotes": [], "source": "S2"}
        for name in ("羅城門", "町村制", "語2", "語3", "語4", "語5", "語6")
    ]
    town_source = source("西市", 7) | {"id": "S2"}
    return {
        "version": 1,
        "title": {"ja": "港の町", "en": "A harbor town", "quotes": [], "sources": ["S1", "S2"]},
        "intro": {"ja": "港の町である。", "en": None, "quotes": [], "sources": ["S2"]},
        "today": None,
        "glossary": terms,
        "building": {"year": 2019, "quote": "駅ビルが完成。", "source": "S1"},
        "extra_sources": [town_source, source("京都駅", 42)],
    }


def place_record(place_id: str, ja: list[str], en: list[str | None]) -> dict:
    return {
        "place_id": place_id,
        "name_ja": "東寺",
        "status": "ai",
        "notice": NOTICE,
        "sources": [source("東寺", 9)],
        "history": [
            {"ja": text, "en": english, "quotes": [], "source": "S1"} for text, english in zip(ja, en, strict=True)
        ],
    }

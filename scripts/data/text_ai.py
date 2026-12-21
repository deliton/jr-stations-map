import json
import re

import text_dates
import text_names

MODEL = "claude-haiku-5-5"
PROMPT_VERSION = 8
EFFORT = "low"
MAX_TOKENS = 16000
TIMELINE_MAX = 12
TOWN_TIMELINE_MAX = 8
PLACES_MAX = 6
GLOSSARY_MAX = 6
HIGHLIGHTS_MAX = 4
HIGHLIGHT_CHARS = 160
LOCAL_NAME_MIN = 2
EVENT_CHARS = 120
ABOUT_CHARS = 400
QUOTE_MIN = 6
SUPPORT_MIN = 0.85
SUPPORT_SLACK = 1
PARAPHRASE = "在的化行取"
REPAIR_ENDS = 6
SPACES = re.compile(r"\s+")
CONTENT = re.compile(r"[\u4e00-\u9fff々\u30a0-\u30ffA-Za-z0-9]")
DATE_PREFIX = re.compile(r"^\s*\d{4}年(?:[（(][^）)]*[）)])?\s*")
ALIAS = re.compile(r"[（(][^）)]*[）)]")
JAPANESE = re.compile(r"[\u3000-\u303f\u3040-\u30ff\u3400-\u4dbf\u4e00-\u9fff\uff00-\uffef]")
NUMBER = re.compile(r"\d+")
SENTENCE = re.compile(r"[^。]+。?")
THIS_STATION = re.compile(r"当駅|当信号場|本駅")
PLANNING = re.compile(r"新駅|駅の?設置|仮称|起工|着工|期成|請願|設置計画")
STATION_SOURCE = "S1"
ERAS = {"Meiji", "Taishō", "Shōwa", "Heisei", "Reiwa"}
TERMS = ((re.compile(r"荷物"), re.compile(r"貨物"), re.compile(r"\bfreight\b", re.I)),)
MUNICIPAL = re.compile(
    r"合併|分村|分立|分離|編入|町村制|[市町村][制政](?:を|が)?施行|[市町村区](?:が|と|名を|に)?(?:誕生|発足|改称|成立)|新設合併"
    r"|を廃し|を設置"
)
TOWN_PART = re.compile(r"一部|大字|境界")
TOWN_NEVER = re.compile(r"協議会|郡制|郡が(?:発足|分立)|郡を編入")
FORMATION = re.compile(r"発足|誕生|成立|改称|[市町村][制政]|合併|を設置")
CRIME = re.compile(r"殺人|殺害|殺し")
OPENING = re.compile(r"として(?:開業|開設|設置)")
DISASTER = re.compile(r"地震|津波|土石流|洪水|氾濫|噴火|豪雨|台風|大火|大雪|雪崩")
LINE_NAME = re.compile(r"[^、。（）()「」\s]{2,12}?線")
ROUTINE = re.compile(
    r"庁舎|役場|役所|国道|道道|県道|バイパス|開通|学校|開校|組合|工業団地|マスコット|周年|保育所|老人ホーム|病院|診療所|消防"
)
TOWN = "S2"
COMMON_WORDS = {
    "industrial",
    "designated",
    "core",
    "special",
    "the",
    "a",
    "an",
    "in",
    "on",
    "at",
    "of",
    "for",
    "to",
    "from",
    "by",
    "with",
    "and",
    "new",
    "former",
    "old",
}
REJECTED_MIN = 3

COMMON_RULES = """決まり:
- 資料に書かれていないことは一切書かない。推測・補足・一般知識の追加は禁止。
- すべて日本語の常体で書く。です・ます調は使わない。名詞で終わる文は「である」で結ぶ（「だ」で結ばない）。
- 主語は省略せず、そのまま読んで分かるように書く。「同社」「同年」「同駅」のように前の文を指す言葉で始めない。
- quote と quotes には、根拠になる資料の文を一字一句そのまま写す（1文ずつ、改行を含めない）。\
text に書く内容は、すべてその quote / quotes の中にあること。\
記事の別の場所にある情報を使うなら、その文も quotes に入れる。
- source には quote を写した資料の id（S1 など）を入れる。
- 範囲や意味を変えない。「当駅では初めて」を「日本で初めて」のように広げない。
- 数は資料に書かれたものだけを書く。並んだ名前を数えて「7町村」のように書かず、「〜など」と書く。
- timeline の year は西暦の整数で、quote の年と同じにする。\
text は1文、60字以内で「〜が開業する」「〜となる」のような現在形で書く。\
年の見出しの下にある月日の行を使うときは、年の見出しではなく、その月日の行を quote に写す。
- 該当がなければ空の配列にする。
"""

REWRITE_SYSTEM = (
    """あなたは駅案内アプリの編集者です。渡された駅の記事（ウィキペディア日本語版の抜粋）だけを読み、\
同じ内容を短く切り出し、言い換えて、アプリの形式に合わせます。

"""
    + COMMON_RULES
    + """- 資料の行に主語がなければ、主語はこの駅である（「北九州鉄道が開設」は「北九州鉄道の駅として開設される」）。
- timeline: この駅の歴史の節目を古い順に最大12件。\
路線や会社の出来事は、この駅の運営者や駅でできること（旅客・貨物・きっぷなど）が変わったときだけ入れる。\
路線の電化・複線化、ほかの駅の出来事、道路・役所・学校の出来事は入れない。\
駅の開業より前の出来事は、この駅について書かれていなければ入れない（新駅の計画や起工は入れる）。\
資料の行にある駅の出来事（廃止・移転・改築など）を落とさない。\
駅で起きた出来事（火災・事故・災害・お召し列車の停車など）も駅の歴史として入れる。\
JR以外の会社（私鉄・市電・地下鉄など）の出来事なら、text の初めに会社名を書く。
- places: 資料が駅の近くにあると書いている名所（寺社、城、博物館、展望台、公園など）を最大6件。\
学校・役所・病院・店・会社・道路・商店街は入れない。name は資料の表記どおりにし、括弧の中の別名は入れない。\
quotes には名前が書かれた文を入れる。資料がその場所を説明している場合だけ、何の場所かを text に1文で書く。\
名前しか書かれていなければ text は空文字にする。
- glossary: 資料の文がその意味を説明している語だけを最大6件。text は quotes の言葉を使った1文の説明。\
資料が意味を説明していない語は入れない。
- about: 駅の紹介文を2〜3文、200字以内。最初の文は「〇〇駅は、」で始める。電報略号は書かない。\
所在地は都道府県と市区町村までにし、郡・大字・字・番地は書かない。\
quotes に根拠の文をすべて写す（文の一部を抜いて写さない）。"""
)

TOWN_SYSTEM = (
    """あなたは駅案内アプリの編集者です。渡された市区町村の記事（ウィキペディア日本語版の抜粋）だけを読み、\
同じ内容を短く切り出し、言い換えて、アプリの形式に合わせます。この文章は、この市区町村にあるすべての駅で共通に使います。

"""
    + COMMON_RULES
    + """- 資料の行に主語がなければ、主語はこの市区町村である。
- timeline: この市区町村の成り立ち（合併・分立・編入・発足・改称・市制や町制の施行など）だけを古い順に最大8件。\
今の市区町村ができた合併と、市制・町制の施行を先に選ぶ。\
町村の一部や大字だけの編入・境界の変更、郡の変更、合併協議会の出来事は入れない。それ以外の出来事も入れない。
- highlights: この市区町村について、資料に書かれた目立つ事実（歴史・自然・文化・災害など）を最大4件。\
timeline に入れた出来事は入れない。\
庁舎・役場・道路・学校・組合・工業団地・病院・マスコット・記念日などの行政や日常の出来事は入れない。\
殺人などの犯罪、催しの中止、人物の名前と肩書きだけの文は入れない。\
text は1〜2文、80字以内で、過去形で書く。資料に年があれば text に年を入れる。"""
)

TRANSLATE_SYSTEM = """You translate the Japanese text of a station guide app into natural English.
Translate only what each field says. Add nothing, drop nothing, keep every year and number as written.
Keep the scope of every statement: "the first time at this station" never becomes "the first in Japan".
Write timeline items in the present simple tense and highlights in the past tense.
Give every year as a Western year only. Never write a Japanese era name or era year \
(昭和44年 is 1969, 文安2年 is 1445).
荷物 is parcels or luggage, never freight; 貨物 is freight.

Names of places, stations, lines, ships and people:
- If a name is in the name table with an English form, use exactly that English form.
- If a name is in the name table with only a kana reading, romanize that reading in modified Hepburn with macrons, \
split into words, and add it to "romanized" as {"ja": name, "en": your romanization}.
- When a reading ends in a word such as 駅, 県, 市, 区, 町, 村, 線, 神社, 城 or 公園, translate that ending \
(Station, Prefecture, City, Ward, Town, Village, Line, Shrine, Castle, Park) and romanize the rest.
- Any other name of a specific place, station, line, train, company, ship or person has no known English form. \
Never guess a reading, and never copy Japanese script into the English text. Say what kind of thing it is instead \
(泉村、須釜村が合併 is "two villages merge", 紀勢西線 is "the former line", 祐徳稲荷神社の最寄駅 is "the nearest \
station \
to a well-known shrine"), unless the name is the subject of a place or glossary item, where the English stays empty.
- When a list mixes names you can write with names you cannot, keep the ones you can and end with "and others" \
(高野村・河辺村・大崎村 with only 河辺 known is "Kabe and other villages"); never write "unnamed".
- Leave out 郡 (district) names everywhere, and in addresses also 大字, 字 and block numbers; \
give only the municipality and prefecture. Leave out a ward (区) name that is not in the name table.
- The English text must contain no Japanese characters or Japanese brackets such as 「」.
- A name written in Latin letters in the Japanese (SUGOCA, HAMA BAR, JK03) stays exactly as written.
- A name in 「」 written only in hiragana is in the name table with its reading: romanize it as above.
- A name in 「」 written in katakana is usually a foreign word: translate it back into that word \
(「シーサイドライナー」 is the Seaside Liner, 「エアポート」 is the Airport), never romanize the katakana.
- A company or organization with an established English name is translated, not described \
(ヤマト運輸 is Yamato Transport, 国鉄 is JNR). Common nouns are translated, never romanized (朝霧 is morning mist).
Translate everything that is not such a name, including companies, organizations, events and common nouns \
(国鉄 is JNR, 阪神・淡路大震災 is the Great Hanshin-Awaji Earthquake, 駅舎 is the station building).
For "places", "name" follows the same rules; leave it empty when the name has no English form or kana reading. \
A place "text" still describes the place without naming it in Japanese.
For "highlights", translate each text the same way as the timeline.
For "glossary", "term" is an English translation of the meaning (複々線 is "quadruple track"), not a romanization.
Return one translation for each item, in the same order."""


def object_schema(properties: dict) -> dict:
    return {
        "type": "object",
        "properties": properties,
        "required": list(properties),
        "additionalProperties": False,
    }


def list_of(properties: dict) -> dict:
    return {"type": "array", "items": object_schema(properties)}


TEXT = {"type": "string"}
QUOTES = {"type": "array", "items": TEXT}

REWRITE_SCHEMA = object_schema(
    {
        "about": object_schema({"text": TEXT, "quotes": QUOTES}),
        "timeline": list_of({"year": {"type": "integer"}, "text": TEXT, "quote": TEXT, "source": TEXT}),
        "places": list_of({"name": TEXT, "text": TEXT, "quotes": QUOTES, "source": TEXT}),
        "glossary": list_of({"term": TEXT, "text": TEXT, "quotes": QUOTES, "source": TEXT}),
    }
)

TOWN_SCHEMA = object_schema(
    {
        "timeline": list_of({"year": {"type": "integer"}, "text": TEXT, "quote": TEXT, "source": TEXT}),
        "highlights": list_of({"text": TEXT, "quotes": QUOTES, "source": TEXT}),
    }
)

TRANSLATE_SCHEMA = object_schema(
    {
        "about": TEXT,
        "timeline": {"type": "array", "items": TEXT},
        "places": list_of({"name": TEXT, "text": TEXT}),
        "glossary": list_of({"term": TEXT, "text": TEXT}),
        "highlights": {"type": "array", "items": TEXT},
        "romanized": list_of({"ja": TEXT, "en": TEXT}),
    }
)


def request(system: str, content: str, schema: dict) -> dict:
    return {
        "model": MODEL,
        "max_tokens": MAX_TOKENS,
        "system": system,
        "messages": [{"role": "user", "content": content}],
        "output_config": {"effort": EFFORT, "format": {"type": "json_schema", "schema": schema}},
    }


def source_block(source: dict) -> str:
    return f'<source id="{source["id"]}" title="{source["title"]}">\n{source["text"]}\n</source>'


def hint_lines(candidates: list[dict]) -> str:
    return "\n".join(f"- {event['year']}: {event['text']}" for event in candidates)


def content_with_hints(header: str, sources: list[dict], candidates: list[dict]) -> str:
    parts = [header, *(source_block(source) for source in sources)]
    if candidates:
        parts.append("<rule_timeline>\n規則で抜き出した年表（参考）:\n" + hint_lines(candidates) + "\n</rule_timeline>")
    return "\n\n".join(parts)


def rewrite_request(name_ja: str, sources: list[dict], candidates: list[dict]) -> dict:
    return request(REWRITE_SYSTEM, content_with_hints(f"駅: {name_ja}", sources, candidates), REWRITE_SCHEMA)


def town_request(name_ja: str, sources: list[dict], candidates: list[dict]) -> dict:
    return request(TOWN_SYSTEM, content_with_hints(f"市区町村: {name_ja}", sources, candidates), TOWN_SCHEMA)


def ja_payload(ja: dict) -> dict:
    return {
        "about": ja["about"]["text"] if ja["about"] else "",
        "timeline": [event["text"] for event in ja["timeline"]],
        "places": [{"name": place["name"], "text": place["text"]} for place in ja["places"]],
        "glossary": [{"term": term["term"], "text": term["text"]} for term in ja["glossary"]],
        "highlights": [item["text"] for item in ja.get("highlights", [])],
    }


def ja_texts(ja: dict) -> list[str]:
    payload = ja_payload(ja)
    places = [f"{place['name']} {place['text']}" for place in payload["places"]]
    terms = [f"{term['term']} {term['text']}" for term in payload["glossary"]]
    return [payload["about"], *payload["timeline"], *places, *terms, *payload["highlights"]]


def translate_request(ja: dict, names: dict[str, dict]) -> dict:
    table = [{key: value for key, value in entry.items() if value} for entry in names.values()]
    content = json.dumps({"names": table, "text": ja_payload(ja)}, ensure_ascii=False, indent=1)
    return request(TRANSLATE_SYSTEM, content, TRANSLATE_SCHEMA)


def squeeze(text: str) -> str:
    return SPACES.sub("", text_dates.normalize(text))


def unsupported(text: str, quotes: list[str], allowed: str) -> tuple[list[str], int]:
    found = set(CONTENT.findall(text_dates.normalize("".join(quotes) + allowed)))
    used = CONTENT.findall(text_dates.normalize(text))
    return [char for char in used if char not in found], len(used)


def support(text: str, quotes: list[str], allowed: str) -> float:
    missing, used = unsupported(text, quotes, allowed)
    return 1 - len(missing) / used if used else 1.0


def routine(quote: str) -> bool:
    return bool(ROUTINE.search(quote)) and not DISASTER.search(quote)


def numbers_in(text: str) -> set[str]:
    return {number.lstrip("0") or "0" for number in NUMBER.findall(text_dates.normalize(text))}


def well_supported(text: str, quotes: list[str], allowed: str) -> bool:
    if numbers_in(text) - numbers_in("".join(quotes) + allowed):
        return False
    missing, used = unsupported(text, quotes, allowed)
    if len(missing) <= SUPPORT_SLACK and all(char in PARAPHRASE for char in missing):
        return True
    return support(text, quotes, allowed) >= SUPPORT_MIN


def quote_problem(quote: str, text: str | None, minimum: int = QUOTE_MIN) -> str | None:
    if text is None:
        return "unknown source"
    plain = squeeze(quote)
    if len(plain) < minimum:
        return "quote too short"
    if plain not in squeeze(text):
        return "quote not in source"
    return None


def quotes_problem(quotes: list[str], text: str | None, minimum: int = QUOTE_MIN) -> str | None:
    if not quotes:
        return "no quote"
    return next((problem for quote in quotes if (problem := quote_problem(quote, text, minimum))), None)


def whole_sentence(quote: str, text: str | None) -> str | None:
    plain = squeeze(quote).rstrip("。")
    if text is None or len(plain) < REPAIR_ENDS * 2:
        return None
    head, tail = plain[:REPAIR_ENDS], plain[-REPAIR_ENDS:]
    matches = {
        sentence.strip()
        for line in text.splitlines()
        for sentence in SENTENCE.findall(line)
        if squeeze(sentence).startswith(head) and squeeze(sentence).rstrip("。").endswith(tail)
    }
    return matches.pop() if len(matches) == 1 else None


def mended(quotes: list[str], text: str | None) -> list[str]:
    fixed = []
    for quote in quotes:
        sentence = whole_sentence(quote, text) if quote_problem(quote, text) == "quote not in source" else None
        fixed.append(sentence or quote)
    return fixed


def town_event_ok(event: dict) -> bool:
    if event.get("source") != TOWN:
        return True
    quote = event.get("quote", "")
    if not MUNICIPAL.search(quote) or TOWN_NEVER.search(quote):
        return False
    return bool(FORMATION.search(quote)) or not TOWN_PART.search(quote)


def formation_first(events: list[dict]) -> list[dict]:
    return sorted(events, key=lambda event: not FORMATION.search(event.get("quote", "")))


def local_first(items: list[dict], station_name: str) -> list[dict]:
    if len(station_name) < LOCAL_NAME_MIN:
        return items
    return sorted(items, key=lambda item: not any(station_name in quote for quote in item["quotes"]))


def before_opening(event: dict, full_name: str, opened_year: int | None) -> bool:
    if opened_year is None or event["year"] >= opened_year:
        return False
    quote = event.get("quote", "")
    if event.get("source") == STATION_SOURCE and PLANNING.search(quote):
        return False
    return not (full_name and full_name in quote) and not THIS_STATION.search(quote)


def heading_of(source: str, quote: str) -> str:
    position = squeeze(source).find(squeeze(quote))
    if position < 0:
        return ""
    before = re.findall(r"【[^】]*】", squeeze(source)[:position])
    return before[-1] if before else ""


class Checker:
    def __init__(
        self, sources: list[dict], station_name: str, opened_year: int | None = None, full_name: str | None = None
    ) -> None:
        self.by_id = {source["id"]: source["text"] for source in sources}
        self.titles = {source["id"]: source.get("title", "") for source in sources}
        self.everything = "\n".join(self.by_id.values())
        self.allowed = station_name + "駅当"
        self.full_name = full_name if full_name is not None else station_name + "駅"
        lead = self.by_id.get("S1", "").split("。", 1)[0]
        self.station_lines = "".join(LINE_NAME.findall(lead))
        self.opened_year = opened_year

    def supported(self, text: str, quotes: list[str], source_id: str = "") -> bool:
        headings = "".join(heading_of(self.everything, quote) for quote in quotes)
        source = self.by_id.get(source_id, self.everything)
        years = "".join(f"{year}年" for quote in quotes for year in text_dates.year_context(source, quote))
        station = self.station_lines if source_id == "S1" else ""
        return well_supported(text, quotes, self.allowed + headings + self.titles.get(source_id, "") + years + station)

    def repaired(self, kind: str, item: dict) -> dict:
        source = self.by_id.get(item.get("source", ""))
        if kind == "about" and "quotes" in item:
            return item | {
                "text": self.with_subject(item.get("text", "")),
                "quotes": mended(item["quotes"], self.everything),
            }
        if kind in ("places", "glossary", "highlights") and "quotes" in item:
            item = item | {"quotes": mended(item["quotes"], source)}
        if kind == "places":
            return item | {"name": ALIAS.sub("", item.get("name", "")).strip()}
        if kind != "timeline":
            return item
        quote = item.get("quote", "")
        bare = DATE_PREFIX.sub("", quote)
        if bare != quote and quote_problem(quote, source) and not quote_problem(bare, source):
            return item | {"quote": bare}
        return item | {"quote": mended([quote], source)[0]}

    def with_subject(self, text: str) -> str:
        first = text.split("。", 1)[0]
        if self.full_name in first or not first.endswith("駅である"):
            return text
        return f"{self.full_name}は、{text}"

    def timeline(self, event: dict) -> str | None:
        source = self.by_id.get(event.get("source", ""))
        problem = quote_problem(event.get("quote", ""), source)
        if problem:
            return problem
        if event["year"] not in text_dates.year_context(source, event["quote"]):
            return "year not in quote"
        if not event["text"].strip() or len(event["text"]) > EVENT_CHARS:
            return "text empty or too long"
        if event["text"].lstrip().startswith("同"):
            return "text starts with a reference to a subject it does not name"
        if before_opening(event, self.full_name, self.opened_year):
            return "before the station opened and not about it"
        if not town_event_ok(event):
            return "town event that is not about the town's formation"
        source_id = event.get("source", "")
        return None if self.supported(event["text"], [event["quote"]], source_id) else "text not supported by quote"

    def place(self, place: dict) -> str | None:
        minimum = min(QUOTE_MIN, max(len(squeeze(place["name"])), 2))
        problem = quotes_problem(place.get("quotes", []), self.by_id.get(place.get("source", "")), minimum)
        if problem:
            return problem
        if not any(squeeze(place["name"]) in squeeze(quote) for quote in place["quotes"]):
            return "name not in quote"
        if place["text"].strip() and not self.supported(
            place["text"], [place["name"], *place["quotes"]], place["source"]
        ):
            return "text not supported by quote"
        return None

    def term(self, term: dict) -> str | None:
        problem = quotes_problem(term.get("quotes", []), self.by_id.get(term.get("source", "")))
        if problem:
            return problem
        if not any(squeeze(term["term"]) in squeeze(quote) for quote in term["quotes"]):
            return "term not in quote"
        if not term["text"].strip() or not self.supported(
            term["text"], [term["term"], *term["quotes"]], term["source"]
        ):
            return "text not supported by quote"
        return None

    def highlight(self, item: dict) -> str | None:
        source_id = item.get("source", "")
        problem = quotes_problem(item.get("quotes", []), self.by_id.get(source_id))
        if problem:
            return problem
        text = item["text"].strip()
        if not text or len(text) > HIGHLIGHT_CHARS:
            return "text empty or too long"
        if text.startswith("同"):
            return "text starts with a reference to a subject it does not name"
        if any(routine(quote) for quote in item["quotes"]):
            return "routine local news"
        if CRIME.search(text):
            return "violent crime"
        return None if self.supported(text, item["quotes"], source_id) else "text not supported by quote"

    def about(self, about: dict) -> str | None:
        if not about["text"].strip() or len(about["text"]) > ABOUT_CHARS:
            return "text empty or too long"
        problem = quotes_problem(about["quotes"], self.everything)
        if problem:
            return problem
        return None if self.supported(about["text"], about["quotes"]) else "text not supported by quote"


def reading_of(name: str, sources: list[dict]) -> str | None:
    return next((source["readings"][name] for source in sources if name in source.get("readings", {})), None)


def validate(
    result: dict,
    sources: list[dict],
    station_name: str = "",
    opened_year: int | None = None,
    full_name: str | None = None,
    timeline_max: int = TIMELINE_MAX,
) -> tuple[dict, list[dict]]:
    checker = Checker(sources, station_name, opened_year, full_name)
    kept: dict = {"about": None}
    dropped: list[dict] = []
    if result.get("about"):
        result = result | {"about": checker.repaired("about", result["about"])}
        problem = checker.about(result["about"])
        if problem:
            dropped.append({"kind": "about", "reason": problem, "item": result["about"]})
        else:
            kept["about"] = result["about"]
    result = result | {"timeline": formation_first(result.get("timeline", []))}
    for kind, check, limit in (
        ("timeline", checker.timeline, timeline_max),
        ("places", checker.place, PLACES_MAX),
        ("glossary", checker.term, GLOSSARY_MAX),
        ("highlights", checker.highlight, HIGHLIGHTS_MAX),
    ):
        kept[kind] = []
        for original in result.get(kind, []):
            item = checker.repaired(kind, original)
            problem = (
                check(item) or duplicate(item, kept[kind]) or ("over the limit" if len(kept[kind]) >= limit else None)
            )
            if problem:
                dropped.append({"kind": kind, "reason": problem, "item": item})
            else:
                kept[kind].append(item)
    kept["timeline"].sort(key=lambda event: event["year"])
    kept["highlights"] = local_first(kept["highlights"], station_name)
    return kept, dropped


def duplicate(item: dict, kept: list[dict]) -> str | None:
    text = item.get("text", "")
    return "same text as another item" if text and any(other.get("text") == text for other in kept) else None


def article_opening(sources: list[dict]) -> int | None:
    station = next((source for source in sources if source["id"] == STATION_SOURCE), None)
    if not station:
        return None
    years = [
        event["year"]
        for event in text_dates.chronology(station["text"])
        if OPENING.search(event["text"]) and event.get("era_ok") is not False
    ]
    return min(years) if years else None


def opening_year(sources: list[dict], database_year: int | None) -> int | None:
    found = [year for year in (database_year, article_opening(sources)) if year is not None]
    return min(found) if found else None


def translation_problem(ja: dict, en: dict) -> str | None:
    if bool(ja["about"]) != bool(en["about"].strip()):
        return "about missing"
    for kind in ("timeline", "places", "glossary", "highlights"):
        if len(ja[kind]) != len(en.get(kind, [])):
            return f"{kind} count differs"
    for event, text in zip(ja["timeline"], en["timeline"], strict=True):
        if str(event["year"]) in event["text"] and str(event["year"]) not in text:
            return "year changed in translation"
    return None


def checked_romanized(en: dict, names: dict[str, dict]) -> tuple[dict[str, str], list[dict]]:
    good: dict[str, str] = {}
    bad: list[dict] = []
    for entry in en["romanized"]:
        known = names.get(entry["ja"])
        if known and known["kana"] and text_names.same_reading(entry["en"], known["kana"]):
            good[entry["ja"]] = entry["en"]
        else:
            bad.append({"kind": "translation", "reason": "romanized name not from a source reading", "item": entry})
    return good, bad


def english_name(name: str, english: str, names: dict[str, dict]) -> str | None:
    known = names.get(name)
    if not known or not english.strip():
        return None
    if known["en"]:
        return known["en"] if text_names.fold(english) == text_names.fold(known["en"]) else None
    return english if text_names.same_reading(english, known["kana"]) else None


def allowed_words(names: dict[str, dict], romanized: dict[str, str]) -> set[str]:
    english = [entry["en"] for entry in names.values() if entry["en"]] + list(romanized.values())
    return {word for text in english for word in text_names.macron_words(text)}


def known_words(names: dict[str, dict], romanized: dict[str, str]) -> set[str]:
    english = [entry["en"] for entry in names.values() if entry["en"]] + list(romanized.values())
    return {text_names.fold(word) for text in english for word in text_names.plain(text).split()} | COMMON_WORDS


def unknown_place(text: str, known: set[str]) -> bool:
    return any(text_names.fold(word) not in known for words in text_names.named_places(text) for word in words)


def wrong_term(ja: str, text: str) -> bool:
    return any(word.search(ja) and not unless.search(ja) and english.search(text) for word, unless, english in TERMS)


def checked_text(
    text: str,
    allowed: set[str],
    dropped: list[dict],
    kind: str,
    known: set[str] | None = None,
    rejected: list[str] | None = None,
    ja: str = "",
) -> str | None:
    reason = None
    if JAPANESE.search(text):
        reason = "Japanese left in English"
    elif text_names.macron_words(text) - allowed or any(name in text for name in rejected or []):
        reason = "romanized name not from a source reading"
    elif known is not None and unknown_place(text, known):
        reason = "place name not from a source"
    elif wrong_term(ja, text):
        reason = "term translated with the wrong meaning"
    if reason:
        dropped.append({"kind": kind, "reason": reason, "item": text})
        return None
    return text


class Merger:
    def __init__(self, en: dict, names: dict[str, dict], sources: list[dict]) -> None:
        self.names = names
        self.sources = sources
        romanized, self.dropped = checked_romanized(en, names)
        self.allowed = allowed_words(names, romanized) | ERAS
        self.known = known_words(names, romanized)
        self.rejected = [
            item["item"]["en"]
            for item in self.dropped
            if len(item["item"]["en"]) >= REJECTED_MIN and not self.listed(item["item"]["en"])
        ]

    def listed(self, english: str) -> bool:
        return all(text_names.fold(word) in self.known for word in text_names.plain(english).split())

    def text(self, text: str, kind: str, ja: str = "") -> str | None:
        return checked_text(text, self.allowed, self.dropped, kind, self.known, self.rejected, ja)

    def event(self, event: dict, text: str) -> dict:
        return {"year": event["year"], "ja": event["text"], "en": self.text(text, "timeline", event["text"])} | {
            "quote": event["quote"],
            "source": event["source"],
        }

    def place(self, place: dict, tr: dict) -> dict:
        return {
            "name_ja": place["name"],
            "reading": reading_of(place["name"], self.sources),
            "name_en": english_name(place["name"], tr["name"], self.names),
            "ja": place["text"],
            "en": self.text(tr["text"], "places", place["text"]) if place["text"] else "",
            "quotes": place["quotes"],
            "source": place["source"],
        }

    def term(self, term: dict, tr: dict) -> dict:
        return {
            "term_ja": term["term"],
            "reading": reading_of(term["term"], self.sources),
            "term_en": self.text(tr["term"], "glossary"),
            "ja": term["text"],
            "en": self.text(tr["text"], "glossary", term["text"]),
            "quotes": term["quotes"],
            "source": term["source"],
        }


def merge(ja: dict, en: dict, names: dict[str, dict] | None = None, sources: list[dict] | None = None) -> dict:
    merger = Merger(en, names or {}, sources or [])
    about = ja["about"]
    record = {
        "about": {
            "ja": about["text"],
            "en": merger.text(en["about"], "about", about["text"]),
            "quotes": about["quotes"],
        }
        if about
        else None,
        "timeline": [merger.event(event, text) for event, text in zip(ja["timeline"], en["timeline"], strict=True)],
        "places": [merger.place(place, tr) for place, tr in zip(ja["places"], en["places"], strict=True)],
        "glossary": [merger.term(term, tr) for term, tr in zip(ja["glossary"], en["glossary"], strict=True)],
        "highlights": [
            {
                "ja": item["text"],
                "en": merger.text(text, "highlights", item["text"]),
                "quotes": item["quotes"],
                "source": item["source"],
            }
            for item, text in zip(ja.get("highlights", []), en.get("highlights", []), strict=True)
        ],
    }
    record["translation_dropped"] = merger.dropped
    return record


def japanese_only(ja: dict, sources: list[dict]) -> dict:
    blank = {
        "about": "",
        "timeline": [""] * len(ja["timeline"]),
        "places": [{"name": "", "text": ""}] * len(ja["places"]),
        "glossary": [{"term": "", "text": ""}] * len(ja["glossary"]),
        "highlights": [""] * len(ja.get("highlights", [])),
        "romanized": [],
    }
    record = merge(ja, blank, {}, sources)
    if record["about"]:
        record["about"]["en"] = None
    for kind, fields in (
        ("timeline", ("en",)),
        ("places", ("en",)),
        ("glossary", ("en", "term_en")),
        ("highlights", ("en",)),
    ):
        for item in record[kind]:
            item.update(dict.fromkeys(fields))
    return record

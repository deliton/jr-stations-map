import json
import re

import text_dates
import text_names

MODEL = "claude-haiku-5-5"
PROMPT_VERSION = 3
EFFORT = "low"
MAX_TOKENS = 16000
TIMELINE_MAX = 12
PLACES_MAX = 6
GLOSSARY_MAX = 6
EVENT_CHARS = 120
ABOUT_CHARS = 400
QUOTE_MIN = 6
SUPPORT_MIN = 0.85
SPACES = re.compile(r"\s+")
CONTENT = re.compile(r"[\u4e00-\u9fff々\u30a0-\u30ffA-Za-z0-9]")
DATE_PREFIX = re.compile(r"^\s*\d{4}年(?:[（(][^）)]*[）)])?\s*")
ALIAS = re.compile(r"[（(][^）)]*[）)]")

REWRITE_SYSTEM = """あなたは駅案内アプリの編集者です。渡された資料（ウィキペディア日本語版の抜粋）だけを読み、\
同じ内容を短く切り出し、言い換えて、アプリの形式に合わせます。

決まり:
- 資料に書かれていないことは一切書かない。推測・補足・一般知識の追加は禁止。
- すべて日本語の常体（だ・である調）で書く。です・ます調は使わない。
- quote と quotes には、根拠になる資料の文を一字一句そのまま写す（1文ずつ、改行を含めない）。\
text に書く内容は、すべてその quote / quotes の中にあること。\
記事の別の場所にある情報を使うなら、その文も quotes に入れる。
- source には quote を写した資料の id（S1 など）を入れる。
- 範囲や意味を変えない。「当駅では初めて」を「日本で初めて」のように広げない。
- timeline: 駅と周辺地域の歴史の節目を古い順に最大12件。year は西暦の整数で、quote の年と同じにする。\
text は1文、60字以内で「〜が開業する」「〜となる」のような現在形で書く。\
年の見出しの下にある月日の行を使うときは、年の見出しではなく、その月日の行を quote に写す。\
JR以外の会社（私鉄・市電・地下鉄など）の出来事なら、text の初めに会社名を書く。
- places: 資料が駅の近くにあると書いている名所（寺社、城、博物館、展望台、公園など）を最大6件。\
学校・役所・病院・店・会社・道路・商店街は入れない。name は資料の表記どおりにし、括弧の中の別名は入れない。\
quotes には名前が書かれた文を入れる。資料がその場所を説明している場合だけ、何の場所かを text に1文で書く。\
名前しか書かれていなければ text は空文字にする。
- glossary: 資料の文がその意味を説明している語だけを最大6件。text は quotes の言葉を使った1文の説明。\
資料が意味を説明していない語は入れない。
- about: 駅の紹介文を2〜3文、200字以内。quotes に根拠の文をすべて写す。
- 該当がなければ空の配列にする。"""

TRANSLATE_SYSTEM = """You translate the Japanese text of a station guide app into natural English.
Translate only what each field says. Add nothing, drop nothing, keep every year and number as written.
Keep the scope of every statement: "the first time at this station" never becomes "the first in Japan".
Write timeline items in the present simple tense.

Names of places, stations, lines, ships and people:
- If a name is in the name table with an English form, use exactly that English form.
- If a name is in the name table with only a kana reading, romanize that reading in modified Hepburn with macrons, \
split into words, and add it to "romanized" as {"ja": name, "en": your romanization}.
- When a reading ends in a word such as 駅, 県, 市, 区, 町, 村, 線, 神社, 城 or 公園, translate that ending \
(Station, Prefecture, City, Ward, Town, Village, Line, Shrine, Castle, Park) and romanize the rest.
- Any other name of a specific place, station, line, ship or person stays in Japanese script inside the English text. \
Never guess a reading.
Translate everything that is not such a name, including companies, organizations, events and common nouns \
(国鉄 is JNR, 阪神・淡路大震災 is the Great Hanshin-Awaji Earthquake, 駅舎 is the station building).
For "places", "name" follows the same rules; leave it empty when the name has no English form or kana reading.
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

TRANSLATE_SCHEMA = object_schema(
    {
        "about": TEXT,
        "timeline": {"type": "array", "items": TEXT},
        "places": list_of({"name": TEXT, "text": TEXT}),
        "glossary": list_of({"term": TEXT, "text": TEXT}),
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


def rewrite_request(name_ja: str, sources: list[dict], candidates: list[dict]) -> dict:
    parts = [f"駅: {name_ja}", *(source_block(source) for source in sources)]
    if candidates:
        parts.append("<rule_timeline>\n規則で抜き出した年表（参考）:\n" + hint_lines(candidates) + "\n</rule_timeline>")
    return request(REWRITE_SYSTEM, "\n\n".join(parts), REWRITE_SCHEMA)


def ja_payload(ja: dict) -> dict:
    return {
        "about": ja["about"]["text"] if ja["about"] else "",
        "timeline": [event["text"] for event in ja["timeline"]],
        "places": [{"name": place["name"], "text": place["text"]} for place in ja["places"]],
        "glossary": [{"term": term["term"], "text": term["text"]} for term in ja["glossary"]],
    }


def ja_texts(ja: dict) -> list[str]:
    payload = ja_payload(ja)
    places = [f"{place['name']} {place['text']}" for place in payload["places"]]
    terms = [f"{term['term']} {term['text']}" for term in payload["glossary"]]
    return [payload["about"], *payload["timeline"], *places, *terms]


def translate_request(ja: dict, names: dict[str, dict]) -> dict:
    table = [{key: value for key, value in entry.items() if value} for entry in names.values()]
    content = json.dumps({"names": table, "text": ja_payload(ja)}, ensure_ascii=False, indent=1)
    return request(TRANSLATE_SYSTEM, content, TRANSLATE_SCHEMA)


def squeeze(text: str) -> str:
    return SPACES.sub("", text_dates.normalize(text))


def support(text: str, quotes: list[str], allowed: str) -> float:
    found = set(CONTENT.findall(text_dates.normalize("".join(quotes) + allowed)))
    used = CONTENT.findall(text_dates.normalize(text))
    return sum(char in found for char in used) / len(used) if used else 1.0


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


def heading_of(source: str, quote: str) -> str:
    position = squeeze(source).find(squeeze(quote))
    if position < 0:
        return ""
    before = re.findall(r"【[^】]*】", squeeze(source)[:position])
    return before[-1] if before else ""


class Checker:
    def __init__(self, sources: list[dict], station_name: str) -> None:
        self.by_id = {source["id"]: source["text"] for source in sources}
        self.everything = "\n".join(self.by_id.values())
        self.allowed = station_name + "駅当"

    def supported(self, text: str, quotes: list[str]) -> bool:
        headings = "".join(heading_of(self.everything, quote) for quote in quotes)
        return support(text, quotes, self.allowed + headings) >= SUPPORT_MIN

    def repaired(self, kind: str, item: dict) -> dict:
        if kind == "places":
            return item | {"name": ALIAS.sub("", item.get("name", "")).strip()}
        if kind != "timeline":
            return item
        source = self.by_id.get(item.get("source", ""))
        quote = item.get("quote", "")
        bare = DATE_PREFIX.sub("", quote)
        if bare != quote and quote_problem(quote, source) and not quote_problem(bare, source):
            return item | {"quote": bare}
        return item

    def timeline(self, event: dict) -> str | None:
        source = self.by_id.get(event.get("source", ""))
        problem = quote_problem(event.get("quote", ""), source)
        if problem:
            return problem
        if event["year"] not in text_dates.year_context(source, event["quote"]):
            return "year not in quote"
        if not event["text"].strip() or len(event["text"]) > EVENT_CHARS:
            return "text empty or too long"
        return None if self.supported(event["text"], [event["quote"]]) else "text not supported by quote"

    def place(self, place: dict) -> str | None:
        minimum = min(QUOTE_MIN, max(len(squeeze(place["name"])), 2))
        problem = quotes_problem(place.get("quotes", []), self.by_id.get(place.get("source", "")), minimum)
        if problem:
            return problem
        if not any(squeeze(place["name"]) in squeeze(quote) for quote in place["quotes"]):
            return "name not in quote"
        if place["text"].strip() and not self.supported(place["text"], [place["name"], *place["quotes"]]):
            return "text not supported by quote"
        return None

    def term(self, term: dict) -> str | None:
        problem = quotes_problem(term.get("quotes", []), self.by_id.get(term.get("source", "")))
        if problem:
            return problem
        if not any(squeeze(term["term"]) in squeeze(quote) for quote in term["quotes"]):
            return "term not in quote"
        if not term["text"].strip() or not self.supported(term["text"], [term["term"], *term["quotes"]]):
            return "text not supported by quote"
        return None

    def about(self, about: dict) -> str | None:
        if not about["text"].strip() or len(about["text"]) > ABOUT_CHARS:
            return "text empty or too long"
        problem = quotes_problem(about["quotes"], self.everything)
        if problem:
            return problem
        return None if self.supported(about["text"], about["quotes"]) else "text not supported by quote"


def reading_of(name: str, sources: list[dict]) -> str | None:
    return next((source["readings"][name] for source in sources if name in source.get("readings", {})), None)


def validate(result: dict, sources: list[dict], station_name: str = "") -> tuple[dict, list[dict]]:
    checker = Checker(sources, station_name)
    kept: dict = {"about": None}
    dropped: list[dict] = []
    problem = checker.about(result["about"])
    if problem:
        dropped.append({"kind": "about", "reason": problem, "item": result["about"]})
    else:
        kept["about"] = result["about"]
    for kind, check, limit in (
        ("timeline", checker.timeline, TIMELINE_MAX),
        ("places", checker.place, PLACES_MAX),
        ("glossary", checker.term, GLOSSARY_MAX),
    ):
        kept[kind] = []
        for original in result[kind]:
            item = checker.repaired(kind, original)
            problem = check(item) or ("over the limit" if len(kept[kind]) >= limit else None)
            if problem:
                dropped.append({"kind": kind, "reason": problem, "item": item})
            else:
                kept[kind].append(item)
    kept["timeline"].sort(key=lambda event: event["year"])
    return kept, dropped


def translation_problem(ja: dict, en: dict) -> str | None:
    if bool(ja["about"]) != bool(en["about"].strip()):
        return "about missing"
    for kind in ("timeline", "places", "glossary"):
        if len(ja[kind]) != len(en[kind]):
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


def checked_text(text: str, allowed: set[str], dropped: list[dict], kind: str) -> str | None:
    if text_names.macron_words(text) - allowed:
        dropped.append({"kind": kind, "reason": "romanized name not from a source reading", "item": text})
        return None
    return text


class Merger:
    def __init__(self, en: dict, names: dict[str, dict], sources: list[dict]) -> None:
        self.names = names
        self.sources = sources
        romanized, self.dropped = checked_romanized(en, names)
        self.allowed = allowed_words(names, romanized)

    def text(self, text: str, kind: str) -> str | None:
        return checked_text(text, self.allowed, self.dropped, kind)

    def event(self, event: dict, text: str) -> dict:
        return {"year": event["year"], "ja": event["text"], "en": self.text(text, "timeline")} | {
            "quote": event["quote"],
            "source": event["source"],
        }

    def place(self, place: dict, tr: dict) -> dict:
        return {
            "name_ja": place["name"],
            "reading": reading_of(place["name"], self.sources),
            "name_en": english_name(place["name"], tr["name"], self.names),
            "ja": place["text"],
            "en": self.text(tr["text"], "places") if place["text"] else "",
            "quotes": place["quotes"],
            "source": place["source"],
        }

    def term(self, term: dict, tr: dict) -> dict:
        return {
            "term_ja": term["term"],
            "reading": reading_of(term["term"], self.sources),
            "term_en": self.text(tr["term"], "glossary"),
            "ja": term["text"],
            "en": self.text(tr["text"], "glossary"),
            "quotes": term["quotes"],
            "source": term["source"],
        }


def merge(ja: dict, en: dict, names: dict[str, dict] | None = None, sources: list[dict] | None = None) -> dict:
    merger = Merger(en, names or {}, sources or [])
    about = ja["about"]
    record = {
        "about": {"ja": about["text"], "en": merger.text(en["about"], "about"), "quotes": about["quotes"]}
        if about
        else None,
        "timeline": [merger.event(event, text) for event, text in zip(ja["timeline"], en["timeline"], strict=True)],
        "places": [merger.place(place, tr) for place, tr in zip(ja["places"], en["places"], strict=True)],
        "glossary": [merger.term(term, tr) for term, tr in zip(ja["glossary"], en["glossary"], strict=True)],
    }
    record["translation_dropped"] = merger.dropped
    return record

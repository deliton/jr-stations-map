import json
import re

import captions
import text_ai
import text_dates
import text_names

STORY_VERSION = 2
TITLES_VERSION = 2
RETRANSLATE_VERSION = 2
TITLE_CHARS = 30
STORY_CHARS = 200
HIGHLIGHT_TITLE_CHARS = 24
BUILDING = re.compile(r"駅舎|駅ビル")
BUILT = re.compile(r"完成|竣工|落成|供用|使用(?:を)?開始|新築|改築|建て替え|建替|改修")
DISAMBIGUATION = re.compile(r" \(.*\)$")
KANA_ONLY = re.compile(r"^[\u3041-\u3096ー]+$")
ADDRESS = re.compile(r"丁目|番地|大字")
ERA_EN = re.compile(r"\b(?:Meiji|Taish[oō]|Sh[oō]wa|Heisei|Reiwa)\s+(?:\d|gannen\b)")
TOWN_SUFFIX_EN = re.compile(r"[A-Za-zĀĒĪŌŪāēīōū]+-(?:shi|chō|cho|machi|mura|son|ku)\b")
TOWN_SOURCE = "S2"
AREA_SUFFIXES = ("都", "道", "府", "県", "市", "町", "村", "区")

STORY_SYSTEM = (
    """あなたは駅案内アプリの編集者です。渡された駅の記事（S1）と、駅がある市区町村の記事（S2）だけを読み、\
アプリの「歴史」画面の見出し、紹介文、「現在」の欄、用語集と、今の駅舎ができた年を作ります。

"""
    + text_ai.COMMON_RULES
    + """- title: 駅の周りの歴史を表す見出しを1つ、25字以内。資料の言葉を使う。見出しは名詞で終わってよい\
（「である」で結ばない）。quotes に根拠の文を写し、source に資料の id を入れる。
- intro: 見出しの下に置く紹介文を1〜2文、150字以内。駅の周りが歴史の中でどんな場所だったかを書く。
- today: 今の駅の様子を1〜2文、150字以内。今の駅舎、乗り入れる路線、駅の周りの今の様子など、\
S1 が今のこととして書いていることだけを書く。所在地は市区町村までにし、丁目・番地は書かない。\
これからの予定は書かない。quotes は S1 から写す。
- glossary: 資料の文がその意味を説明している語を、下に示す既にある語を除いて最大{room}件。\
text は quotes の言葉を使った1文の説明。資料が意味を説明していない語は入れない。
- building: 今の駅舎（駅ビル）が完成した、または使われ始めた年。S1 にその文があれば year にその西暦、\
quote にその文を1文写す。なければ year を 0、quote を空文字にする。"""
)

TITLES_SYSTEM = """あなたは駅案内アプリの編集者です。市区町村についての短い文が並んでいます。\
それぞれの文に、アプリで文の上に出す見出しを1つずつ付けます。
決まり:
- 見出しは20字以内で、その文に書かれた言葉だけを使う。文に書かれていないことを足さない。
- 名詞で終わってよい。「同」で始めない。
- 文と同じ順番で、文と同じ数だけ返す。"""

STORY_SCHEMA = text_ai.object_schema(
    {
        "title": text_ai.object_schema({"text": text_ai.TEXT, "quotes": text_ai.QUOTES, "source": text_ai.TEXT}),
        "intro": text_ai.object_schema({"text": text_ai.TEXT, "quotes": text_ai.QUOTES}),
        "today": text_ai.object_schema({"text": text_ai.TEXT, "quotes": text_ai.QUOTES}),
        "glossary": text_ai.list_of(
            {"term": text_ai.TEXT, "text": text_ai.TEXT, "quotes": text_ai.QUOTES, "source": text_ai.TEXT}
        ),
        "building": text_ai.object_schema({"year": {"type": "integer"}, "quote": text_ai.TEXT}),
    }
)

STORY_TRANSLATE_SCHEMA = text_ai.object_schema(
    {
        "title": text_ai.TEXT,
        "intro": text_ai.TEXT,
        "today": text_ai.TEXT,
        "glossary": text_ai.list_of({"term": text_ai.TEXT, "text": text_ai.TEXT}),
        "romanized": text_ai.list_of({"ja": text_ai.TEXT, "en": text_ai.TEXT}),
    }
)

TITLES_SCHEMA = text_ai.object_schema({"titles": {"type": "array", "items": text_ai.TEXT}})

LIST_TRANSLATE_SCHEMA = text_ai.object_schema(
    {
        "items": {"type": "array", "items": text_ai.TEXT},
        "romanized": text_ai.list_of({"ja": text_ai.TEXT, "en": text_ai.TEXT}),
    }
)

STORY_TRANSLATE_NOTE = """
"title" is a short headline: keep it short, with no full stop. "intro" and "today" are in the present tense \
unless they tell what happened in the past."""

LIST_TRANSLATE_NOTE = """
The text is a list under "items". Return one translation for each item, in the same order, in "items"."""

TITLE_TRANSLATE_NOTE = """
Each item is a short heading: start it with a capital letter, write no full stop, and keep it under eight words."""

RETRY_NOTE = """
An earlier translation of these items was not used, for these reasons: {reasons}. Avoid them."""


def room_for(glossary: list[dict]) -> int:
    return max(text_ai.GLOSSARY_MAX - len(glossary), 0)


def story_request(name_ja: str, sources: list[dict], glossary: list[dict]) -> dict:
    known = "、".join(term["term_ja"] for term in glossary) or "なし"
    header = f"駅: {name_ja}\n既にある用語: {known}"
    content = "\n\n".join([header, *(text_ai.source_block(source) for source in sources)])
    system = STORY_SYSTEM.replace("{room}", str(room_for(glossary)))
    return text_ai.request(system, content, STORY_SCHEMA)


def titles_request(highlights: list[dict]) -> dict:
    content = json.dumps({"texts": [item["ja"] for item in highlights]}, ensure_ascii=False, indent=1)
    return text_ai.request(TITLES_SYSTEM, content, TITLES_SCHEMA)


def translate(content: dict, schema: dict, note: str) -> dict:
    return text_ai.request(text_ai.TRANSLATE_SYSTEM + note, json.dumps(content, ensure_ascii=False, indent=1), schema)


def area_english(labels: dict[str, str], name: str) -> set[str]:
    found = (labels.get(f"{name}{suffix}") for suffix in AREA_SUFFIXES)
    return {text_names.place_en(english).removesuffix(" Prefecture") for english in found if english}


def short_labels(labels: dict[str, str]) -> dict[str, str]:
    return {
        name: english
        for name, english in labels.items()
        if labels.get(f"{name}駅") == f"{english} Station" and english not in area_english(labels, name)
    }


def contextual_labels(texts: list[str], labels: dict[str, str]) -> dict[str, str]:
    shorts = short_labels(labels)
    joined = "\n".join(texts)
    return {name: english for name, english in labels.items() if name not in shorts or f"{name}駅" in joined}


def plain_area_labels(source: dict) -> dict:
    if source.get("id") != TOWN_SOURCE:
        return source
    labels = {name: text_names.place_en(english) for name, english in source.get("labels", {}).items()}
    return source | {"labels": labels}


def name_table(texts: list[str], sources: list[dict], labels: dict[str, str]) -> dict[str, dict]:
    plain = [plain_area_labels(source) for source in sources]
    shown = text_names.table(texts, plain, contextual_labels(texts, labels))
    full = text_names.table(texts, plain, labels)
    return shown | {name: entry | {"hidden": True} for name, entry in full.items() if name not in shown}


def wrong_station_name(ja: str, english: str, shorts: dict[str, str]) -> bool:
    return any(name in ja and f"{name}駅" not in ja and short in english for name, short in shorts.items())


def english_problem(ja: str, english: str) -> str | None:
    if ERA_EN.search(english):
        return "era name in English"
    if TOWN_SUFFIX_EN.search(english):
        return "municipality suffix in English"
    return None


def retry_reason(ja: str | None, english: str | None, shorts: dict[str, str]) -> str | None:
    if not ja or english is None:
        return None
    if wrong_station_name(ja, english, shorts):
        return "station name used for another place"
    return english_problem(ja, english)


def visible_names(names: dict[str, dict]) -> list[dict]:
    return [
        {key: value for key, value in entry.items() if value} for entry in names.values() if not entry.get("hidden")
    ]


def story_translate_request(story: dict, names: dict[str, dict]) -> dict:
    text = {
        "title": story["title"]["text"] if story["title"] else "",
        "intro": story["intro"]["text"] if story["intro"] else "",
        "today": story["today"]["text"] if story["today"] else "",
        "glossary": [{"term": term["term"], "text": term["text"]} for term in story["glossary"]],
    }
    return translate({"names": visible_names(names), "text": text}, STORY_TRANSLATE_SCHEMA, STORY_TRANSLATE_NOTE)


def list_translate_request(
    items: list[str], names: dict[str, dict], reasons: list[str] | None = None, headings: bool = False
) -> dict:
    note = LIST_TRANSLATE_NOTE + (TITLE_TRANSLATE_NOTE if headings else "")
    note += RETRY_NOTE.replace("{reasons}", "; ".join(sorted(set(reasons)))) if reasons else ""
    return translate({"names": visible_names(names), "text": {"items": items}}, LIST_TRANSLATE_SCHEMA, note)


def story_texts(story: dict) -> list[str]:
    parts = [story[key]["text"] for key in ("title", "intro", "today") if story[key]]
    return parts + [f"{term['term']} {term['text']}" for term in story["glossary"]]


class StoryChecker(text_ai.Checker):
    def __init__(self, sources: list[dict], station_name: str, full_name: str, known_terms: list[str]) -> None:
        super().__init__(sources, station_name, None, full_name)
        self.known_terms = set(known_terms)

    def short(self, item: dict, limit: int, source_id: str = "") -> str | None:
        text = item.get("text", "").strip()
        if not text or len(text) > limit:
            return "text empty or too long"
        if text.startswith("同"):
            return "text starts with a reference to a subject it does not name"
        if captions.japanese(text) is None:
            return "character the app's font cannot draw"
        source = self.by_id.get(source_id) if source_id else self.everything
        problem = text_ai.quotes_problem(item.get("quotes", []), source)
        if problem:
            return problem
        return None if self.supported(text, item["quotes"], source_id) else "text not supported by quote"

    def title(self, item: dict) -> str | None:
        return self.short(item, TITLE_CHARS)

    def intro(self, item: dict) -> str | None:
        return self.short(item, STORY_CHARS)

    def today(self, item: dict) -> str | None:
        if ADDRESS.search(item.get("text", "")):
            return "address below the municipality"
        return self.short(item, STORY_CHARS, text_ai.STATION_SOURCE)

    def new_term(self, item: dict) -> str | None:
        if item.get("term") in self.known_terms:
            return "term already in the glossary"
        return self.term(item)

    def building(self, item: dict) -> str | None:
        year, quote = item.get("year") or 0, item.get("quote", "")
        if not year:
            return "no year"
        source = self.by_id.get(text_ai.STATION_SOURCE)
        problem = text_ai.quote_problem(quote, source)
        if problem:
            return problem
        if not BUILDING.search(quote) or not BUILT.search(quote):
            return "quote is not about the station building"
        return None if year in text_dates.year_context(source, quote) else "year not in quote"


def mended_item(item: dict | None, checker: StoryChecker) -> dict | None:
    if not item:
        return None
    return item | {"quotes": text_ai.mended(item.get("quotes", []), checker.everything)}


def single(kind: str, item: dict | None, check, dropped: list[dict]) -> dict | None:
    if not item or not item.get("text", "").strip():
        return None
    problem = check(item)
    if problem:
        dropped.append({"kind": kind, "reason": problem, "item": item})
        return None
    return item


def story_terms(reply: dict, checker: StoryChecker, room: int, dropped: list[dict]) -> list[dict]:
    kept: list[dict] = []
    for original in reply.get("glossary", []):
        item = checker.repaired("glossary", original)
        problem = (
            checker.new_term(item) or text_ai.duplicate(item, kept) or ("over the limit" if len(kept) >= room else None)
        )
        if problem:
            dropped.append({"kind": "glossary", "reason": problem, "item": item})
        else:
            kept.append(item)
    return kept


def checked_building(reply: dict, checker: StoryChecker, dropped: list[dict]) -> dict | None:
    item = reply.get("building") or {}
    if not item.get("year") and not item.get("quote"):
        return None
    problem = checker.building(item)
    if problem:
        dropped.append({"kind": "building", "reason": problem, "item": item})
        return None
    return {"year": item["year"], "quote": item["quote"], "source": text_ai.STATION_SOURCE}


def validate_story(reply: dict, checker: StoryChecker, room: int) -> tuple[dict, list[dict]]:
    dropped: list[dict] = []
    story = {
        "title": single("title", mended_item(reply.get("title"), checker), checker.title, dropped),
        "intro": single("intro", mended_item(reply.get("intro"), checker), checker.intro, dropped),
        "today": single("today", mended_item(reply.get("today"), checker), checker.today, dropped),
        "glossary": story_terms(reply, checker, room, dropped),
        "building": checked_building(reply, checker, dropped),
    }
    return story, dropped


def story_problem(story: dict, en: dict) -> str | None:
    for key in ("title", "intro", "today"):
        if bool(story[key]) != bool(en.get(key, "").strip()):
            return f"{key} missing"
    if len(story["glossary"]) != len(en.get("glossary", [])):
        return "glossary count differs"
    return None


def story_part(item: dict | None, text: str, merger: text_ai.Merger, kind: str) -> dict | None:
    if not item:
        return None
    sources = sorted({source for quote in item["quotes"] for source in quote_sources(quote, merger.sources)})
    english = merger.text(text, kind, item["text"]) if text else None
    if english and english_problem(item["text"], english):
        merger.dropped.append({"kind": kind, "reason": english_problem(item["text"], english), "item": english})
        english = None
    return {"ja": item["text"], "en": english} | {
        "quotes": item["quotes"],
        "sources": sources,
    }


def quote_sources(quote: str, sources: list[dict]) -> list[str]:
    plain = text_ai.squeeze(quote)
    return [source["id"] for source in sources if plain in text_ai.squeeze(source["text"])]


def merge_story(story: dict, en: dict | None, names: dict[str, dict], sources: list[dict]) -> dict:
    blank = {"title": "", "intro": "", "today": "", "glossary": [{"term": "", "text": ""}] * len(story["glossary"])}
    translation = en or blank | {"romanized": []}
    merger = text_ai.Merger(translation, names, sources)
    terms = [merger.term(term, tr) for term, tr in zip(story["glossary"], translation["glossary"], strict=True)]
    if en is None:
        for term in terms:
            term.update({"en": None, "term_en": None})
    merged = {key: story_part(story[key], translation[key], merger, key) for key in ("title", "intro", "today")}
    return merged | {"glossary": terms, "building": story["building"], "translation_dropped": merger.dropped}


def checked_titles(highlights: list[dict], titles: list[str]) -> tuple[list[str | None], list[dict]]:
    if len(titles) != len(highlights):
        return [None] * len(highlights), [{"kind": "titles", "reason": "title count differs", "item": titles}]
    kept: list[str | None] = []
    dropped: list[dict] = []
    for item, title in zip(highlights, titles, strict=True):
        problem = title_problem(title.strip(), item["ja"])
        if problem:
            dropped.append({"kind": "titles", "reason": problem, "item": title})
        kept.append(None if problem else title.strip())
    return kept, dropped


def title_problem(title: str, text: str) -> str | None:
    if not title or len(title) > HIGHLIGHT_TITLE_CHARS:
        return "title empty or too long"
    if title.startswith("同"):
        return "title starts with a reference to a subject it does not name"
    return None if text_ai.well_supported(title, [text], "") else "title not supported by its text"


def checked_list(
    items: list[str], en: dict, names: dict[str, dict], sources: list[dict], dropped: list[dict] | None = None
) -> list[str | None]:
    translations = en.get("items", [])
    if len(translations) != len(items):
        return [None] * len(items)
    merger = text_ai.Merger(en, names, sources)
    kept = [
        merger.text(text, "translation", ja) if text.strip() else None
        for ja, text in zip(items, translations, strict=True)
    ]
    for index, (ja, text) in enumerate(zip(items, kept, strict=True)):
        if text and (problem := english_problem(ja, text)):
            merger.dropped.append({"kind": "translation", "reason": problem, "item": text})
            kept[index] = None
    if dropped is not None:
        dropped += merger.dropped
    return kept


def stale(ja: str | None, english: str | None, shorts: dict[str, str]) -> bool:
    return bool(ja) and (english is None or retry_reason(ja, english, shorts) is not None)


def story_items(record: dict) -> list[tuple[dict, str, str]]:
    story = record.get("story") or {}
    return [(story[key], "en", story[key]["ja"]) for key in ("title", "intro", "today") if story.get(key)]


def record_items(record: dict) -> list[tuple[dict, str, str]]:
    found = [(record["about"], "en", record["about"].get("ja"))] if record.get("about") else []
    for kind in ("timeline", "highlights", "glossary", "history"):
        found += [(item, "en", item.get("ja")) for item in record.get(kind, [])]
    found += [(item, "title_en", item.get("title_ja")) for item in record.get("highlights", []) if item.get("title_ja")]
    return found + story_items(record)


def missing_items(record: dict, shorts: dict[str, str] | None = None) -> list[tuple[dict, str, str]]:
    return [(item, key, ja) for item, key, ja in record_items(record) if stale(ja, item.get(key), shorts or {})]


def retry_reasons(items: list[tuple[dict, str, str]], shorts: dict[str, str]) -> list[str]:
    found = (retry_reason(ja, item.get(key), shorts) for item, key, ja in items)
    return [reason for reason in found if reason]


def rejected_reasons(record: dict) -> list[str]:
    return [
        str(item.get("reason"))
        for item in record.get("dropped", [])
        if item.get("kind") in ("about", "timeline", "highlights", "glossary", "translation")
        and not str(item.get("reason", "")).startswith(("quote", "text", "year", "same", "over", "term", "name"))
    ]


def station_reading(record_name: str, sources: list[dict]) -> dict | None:
    station = next((source for source in sources if source["id"] == text_ai.STATION_SOURCE), None)
    if not station:
        return None
    title = DISAMBIGUATION.sub("", station["title"])
    name = DISAMBIGUATION.sub("", record_name)
    reading = station.get("readings", {}).get(title)
    if title != name or not reading or not KANA_ONLY.match(reading):
        return None
    return {"name_ja": title, "kana": reading}

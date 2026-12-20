import json
import re

import text_dates

MODEL = "claude-haiku-5-5"
EFFORT = "low"
MAX_TOKENS = 16000
TIMELINE_MAX = 12
PLACES_MAX = 6
GLOSSARY_MAX = 6
EVENT_CHARS = 120
ABOUT_CHARS = 400
SPACES = re.compile(r"\s+")

REWRITE_SYSTEM = """あなたは駅案内アプリの編集者です。渡された資料（ウィキペディア日本語版の抜粋）だけを読み、\
同じ内容を短く切り出し、言い換えて、アプリの形式に合わせます。

決まり:
- 資料に書かれていないことは一切書かない。推測・補足・一般知識の追加は禁止。
- すべて日本語で書く。
- 各項目の quote には、その項目の根拠になる資料の文を一字一句そのまま写す（改行を含めない一文）。
- source には quote を写した資料の id（S1 など）を入れる。
- timeline: 駅と周辺地域の歴史の節目を古い順に最大12件。year は西暦の整数。和暦しかない場合は西暦に直す。\
text は1文、60字以内。
- places: 資料が駅の近くにあると書いている名所（寺社、城、博物館、展望台、公園など）を最大6件。\
text は何の場所かを1文で。
- glossary: アプリの読者が知らないかもしれない語（旧国名、制度、鉄道用語など）を最大6件。\
reading はひらがな、text は1文の説明。
- about: 駅の紹介文を2〜3文、200字以内。quotes に根拠の文を写す。
- 該当がなければ空の配列にする。"""

TRANSLATE_SYSTEM = """You translate the Japanese text of a station guide app into natural English.
Translate only what each field says. Add nothing, drop nothing, keep every year and number as written.
Use Hepburn romanization with macrons for Japanese names (Nishi-Akashi Station, San'yō Main Line).
Return one translation for each item, in the same order."""

QUOTED_ITEM = {
    "quote": {"type": "string"},
    "source": {"type": "string"},
}


def object_schema(properties: dict) -> dict:
    return {
        "type": "object",
        "properties": properties,
        "required": list(properties),
        "additionalProperties": False,
    }


def list_of(properties: dict) -> dict:
    return {"type": "array", "items": object_schema(properties)}


REWRITE_SCHEMA = object_schema(
    {
        "about": object_schema({"text": {"type": "string"}, "quotes": {"type": "array", "items": {"type": "string"}}}),
        "timeline": list_of({"year": {"type": "integer"}, "text": {"type": "string"}, **QUOTED_ITEM}),
        "places": list_of({"name": {"type": "string"}, "text": {"type": "string"}, **QUOTED_ITEM}),
        "glossary": list_of(
            {"term": {"type": "string"}, "reading": {"type": "string"}, "text": {"type": "string"}, **QUOTED_ITEM}
        ),
    }
)

TRANSLATE_SCHEMA = object_schema(
    {
        "about": {"type": "string"},
        "timeline": {"type": "array", "items": {"type": "string"}},
        "places": list_of({"name": {"type": "string"}, "text": {"type": "string"}}),
        "glossary": list_of({"term": {"type": "string"}, "text": {"type": "string"}}),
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


def translate_request(ja: dict) -> dict:
    payload = {
        "about": ja["about"]["text"] if ja["about"] else "",
        "timeline": [event["text"] for event in ja["timeline"]],
        "places": [{"name": place["name"], "text": place["text"]} for place in ja["places"]],
        "glossary": [{"term": term["term"], "text": term["text"]} for term in ja["glossary"]],
    }
    return request(TRANSLATE_SYSTEM, json.dumps(payload, ensure_ascii=False, indent=1), TRANSLATE_SCHEMA)


def squeeze(text: str) -> str:
    return SPACES.sub("", text_dates.normalize(text))


def quoted(item: dict, by_id: dict[str, str]) -> str | None:
    text = by_id.get(item.get("source", ""))
    if text is None:
        return "unknown source"
    quote = squeeze(item.get("quote", ""))
    if len(quote) < 6 or quote not in squeeze(text):
        return "quote not in source"
    return None


def timeline_problem(event: dict, by_id: dict[str, str]) -> str | None:
    problem = quoted(event, by_id)
    if problem:
        return problem
    if event["year"] not in text_dates.year_context(by_id[event["source"]], event["quote"]):
        return "year not in quote"
    if not event["text"].strip() or len(event["text"]) > EVENT_CHARS:
        return "text empty or too long"
    return None


def place_problem(place: dict, by_id: dict[str, str]) -> str | None:
    problem = quoted(place, by_id)
    if problem:
        return problem
    if squeeze(place["name"]) not in squeeze(place["quote"]):
        return "name not in quote"
    return None


def term_problem(term: dict, by_id: dict[str, str]) -> str | None:
    problem = quoted(term, by_id)
    if problem:
        return problem
    if squeeze(term["term"]) not in squeeze(term["quote"]):
        return "term not in quote"
    return None


def about_problem(about: dict, by_id: dict[str, str]) -> str | None:
    if not about["text"].strip() or len(about["text"]) > ABOUT_CHARS:
        return "text empty or too long"
    everything = squeeze("\n".join(by_id.values()))
    quotes = [squeeze(quote) for quote in about["quotes"]]
    if not quotes or any(len(quote) < 6 or quote not in everything for quote in quotes):
        return "quote not in source"
    return None


CHECKS = (
    ("timeline", timeline_problem, TIMELINE_MAX),
    ("places", place_problem, PLACES_MAX),
    ("glossary", term_problem, GLOSSARY_MAX),
)


def validate(result: dict, sources: list[dict]) -> tuple[dict, list[dict]]:
    by_id = {source["id"]: source["text"] for source in sources}
    kept: dict = {"about": None}
    dropped: list[dict] = []
    problem = about_problem(result["about"], by_id)
    if problem:
        dropped.append({"kind": "about", "reason": problem, "item": result["about"]})
    else:
        kept["about"] = result["about"]
    for kind, check, limit in CHECKS:
        kept[kind] = []
        for item in result[kind]:
            problem = check(item, by_id) or ("over the limit" if len(kept[kind]) >= limit else None)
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


def merge(ja: dict, en: dict) -> dict:
    about = ja["about"]
    return {
        "about": {"ja": about["text"], "en": en["about"], "quotes": about["quotes"]} if about else None,
        "timeline": [
            {"year": event["year"], "ja": event["text"], "en": text, "quote": event["quote"], "source": event["source"]}
            for event, text in zip(ja["timeline"], en["timeline"], strict=True)
        ],
        "places": [
            {"name_ja": place["name"], "name_en": tr["name"], "ja": place["text"], "en": tr["text"]}
            | {"quote": place["quote"], "source": place["source"]}
            for place, tr in zip(ja["places"], en["places"], strict=True)
        ],
        "glossary": [
            {"term_ja": term["term"], "reading": term["reading"], "term_en": tr["term"]}
            | {"ja": term["text"], "en": tr["text"], "quote": term["quote"], "source": term["source"]}
            for term, tr in zip(ja["glossary"], en["glossary"], strict=True)
        ],
    }

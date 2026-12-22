import captions
import text_ai
import text_names
import text_sections
import text_sources

PLACE_VERSION = 1
PLACE_LIMIT = 8000
PARAGRAPHS_MAX = 4
PARAGRAPH_CHARS = 220
PLACE_SECTIONS = (text_sections.LEAD, "歴史", "沿革", "由緒", "縁起", "概要", "起源")

PLACE_SYSTEM = (
    """あなたは観光案内アプリの編集者です。渡された場所（寺社、城、博物館、公園など）の記事\
（ウィキペディア日本語版の抜粋）だけを読み、アプリの場所の画面にある「歴史」の欄を書きます。

"""
    + text_ai.COMMON_RULES
    + """- 資料の行に主語がなければ、主語はこの場所である。
- history: この場所の成り立ちと歴史を、古い順に段落で最大4つ。各段落は2〜3文、200字以内。\
年があれば text に入れる。quotes に根拠の文をすべて写し、source に資料の id を入れる。
- 場所の様子や見どころだけで歴史が書かれていなければ、history は空の配列にする。"""
)

PLACE_SCHEMA = text_ai.object_schema(
    {"history": text_ai.list_of({"text": text_ai.TEXT, "quotes": text_ai.QUOTES, "source": text_ai.TEXT})}
)


def collect(qid: str, request=text_sources.request_json) -> list[dict]:
    item = text_sources.entity(qid, request)
    title = text_sources.jawiki_title(item)
    page = text_sources.article(title, request) if title else None
    found = text_sources.source("S1", page, PLACE_SECTIONS, PLACE_LIMIT) if page else None
    return [found | {"labels": text_sources.label_pair(item)}] if found else []


def place_request(name_ja: str, sources: list[dict]) -> dict:
    content = "\n\n".join([f"場所: {name_ja}", *(text_ai.source_block(source) for source in sources)])
    return text_ai.request(PLACE_SYSTEM, content, PLACE_SCHEMA)


class PlaceChecker(text_ai.Checker):
    def __init__(self, sources: list[dict], name_ja: str) -> None:
        super().__init__(sources, name_ja, None, name_ja)

    def paragraph(self, item: dict) -> str | None:
        text = item.get("text", "").strip()
        if not text or len(text) > PARAGRAPH_CHARS:
            return "text empty or too long"
        if text.startswith("同"):
            return "text starts with a reference to a subject it does not name"
        if captions.japanese(text) is None:
            return "character the app's font cannot draw"
        source_id = item.get("source", "")
        problem = text_ai.quotes_problem(item.get("quotes", []), self.by_id.get(source_id))
        if problem:
            return problem
        return None if self.supported(text, item["quotes"], source_id) else "text not supported by quote"


def validate(reply: dict, sources: list[dict], name_ja: str) -> tuple[list[dict], list[dict]]:
    checker = PlaceChecker(sources, name_ja)
    kept: list[dict] = []
    dropped: list[dict] = []
    for original in reply.get("history", []):
        item = original | {
            "quotes": text_ai.mended(original.get("quotes", []), checker.by_id.get(original.get("source")))
        }
        problem = (
            checker.paragraph(item)
            or text_ai.duplicate(item, kept)
            or ("over the limit" if len(kept) >= PARAGRAPHS_MAX else None)
        )
        if problem:
            dropped.append({"kind": "history", "reason": problem, "item": item})
        else:
            kept.append(item)
    return kept, dropped


def labels_for(place: dict) -> dict[str, str]:
    if place.get("name_ja") and place.get("name_en"):
        return {place["name_ja"]: place["name_en"]}
    return {}


def names_for(history: list[dict], sources: list[dict], labels: dict[str, str]) -> dict[str, dict]:
    return text_names.table([item["text"] for item in history], sources, labels)


def merged(history: list[dict], english: list[str | None]) -> list[dict]:
    return [
        {"ja": item["text"], "en": text, "quotes": item["quotes"], "source": item["source"]}
        for item, text in zip(history, english, strict=True)
    ]

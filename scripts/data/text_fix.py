import json
from pathlib import Path

LISTS = ("timeline", "places", "glossary", "highlights")
STORY = ("title", "intro", "today")
TRANSLATED = ("en", "term_en", "title_en")
TOWN_NAME = "town_name"

English = dict[str, dict[tuple[str, str], dict]]


def load(path: Path) -> list[dict]:
    return json.loads(path.read_text(encoding="utf-8")) if path.exists() else []


def target_of(record: dict) -> str | None:
    return record.get("station_id") or record.get("town_id") or record.get("place_id")


def item_text(kind: str, item: dict) -> str:
    return item.get("ja") or ""


def changed_item(item: dict, correction: dict) -> dict:
    return item | {"ja": correction["ja"], "en": correction.get("en")}


def apply_one(record: dict, correction: dict) -> bool:
    kind = correction["kind"]
    if kind == "about":
        if correction.get("drop"):
            record["about"] = None
        elif record.get("about"):
            record["about"] = changed_item(record["about"], correction)
        else:
            record["about"] = {"ja": correction["ja"], "en": correction.get("en"), "quotes": []}
        return True
    items = record.get(kind)
    if kind not in LISTS or items is None:
        return False
    found = [index for index, item in enumerate(items) if item_text(kind, item) == correction["match"]]
    if len(found) != 1:
        return False
    index = found[0]
    if correction.get("drop"):
        del items[index]
    else:
        items[index] = changed_item(items[index], correction)
    return True


def apply(record: dict, corrections: list[dict]) -> tuple[bool, list[str]]:
    done = record.setdefault("corrected", [])
    changed = False
    unmatched = []
    for correction in corrections:
        if correction["target"] != target_of(record) or correction["id"] in done:
            continue
        if apply_one(record, correction):
            done.append(correction["id"])
            changed = True
        else:
            unmatched.append(correction["id"])
    return changed, unmatched


def load_english(path: Path) -> English:
    found: English = {}
    for entry in load(path):
        text = {field: entry[field] for field in TRANSLATED if field in entry}
        found.setdefault(entry["target"], {})[entry["kind"], entry["match"]] = text
    return found


def translatable(record: dict) -> list[tuple[str, dict]]:
    story = record.get("story") or {}
    items = [("about", record.get("about"))] + [(kind, story.get(kind)) for kind in STORY]
    items += [
        (kind, item) for kind in ("timeline", "glossary", "highlights", "history") for item in record.get(kind) or ()
    ]
    items += [("glossary", item) for item in story.get("glossary") or ()]
    return [(kind, item) for kind, item in items if item]


def translate(record: dict, english: English) -> bool:
    texts = english.get(target_of(record) or "", {})
    changed = False
    for kind, item in translatable(record) if texts else ():
        text = texts.get((kind, item.get("ja") or ""), {})
        if any(item.get(field) != value for field, value in text.items()):
            item.update(text)
            changed = True
    name = texts.get((TOWN_NAME, record.get("name_ja") or ""))
    if name and record.get("name_en") != name["en"]:
        record["name_en"] = name["en"]
        changed = True
    return changed

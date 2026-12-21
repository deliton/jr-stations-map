import json
from pathlib import Path

LISTS = ("timeline", "places", "glossary", "highlights")


def load(path: Path) -> list[dict]:
    return json.loads(path.read_text(encoding="utf-8")) if path.exists() else []


def target_of(record: dict) -> str | None:
    return record.get("station_id") or record.get("town_id")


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

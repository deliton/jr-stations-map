import json
from pathlib import Path

RULES = Path(__file__).with_name("place_rules.json")
NAMES = Path(__file__).with_name("place_names.json")
FIELDS = ("founded", "lat", "lon", "name_ja", "name_en", "name_kana", "summary_ja", "summary_en")
NOTES = {"source", "reason"}
SECTIONS = {"corrections": "correction", "left_out": "omission", "still_open": "exception"}


class PlaceRulesError(RuntimeError):
    pass


def sourced(kind: str, rules: dict[str, dict]) -> None:
    for item, rule in rules.items():
        if not rule.get("source", "").startswith("https://"):
            raise PlaceRulesError(f"{kind} for {item} has no source")


def load(path: Path = RULES) -> dict[str, dict[str, dict]]:
    raw = {section: {} for section in SECTIONS} | json.loads(path.read_text(encoding="utf-8"))
    for section, kind in SECTIONS.items():
        sourced(kind, raw[section])
    for item, rule in raw["corrections"].items():
        if not set(rule) - NOTES <= set(FIELDS):
            raise PlaceRulesError(f"correction for {item} changes a field that cannot be corrected")
    return raw


def names(path: Path = NAMES) -> dict[str, dict[str, str]]:
    return json.loads(path.read_text(encoding="utf-8"))


def corrected(place: dict, rule: dict | None) -> dict:
    if rule is None:
        return place
    changed = place | {field: rule[field] for field in FIELDS if field in rule}
    return changed | ({"founded_source": rule["source"]} if "founded" in rule else {})


def apply(places: list[dict], corrections: dict[str, dict]) -> list[dict]:
    return [corrected(place, corrections.get(place["id"])) for place in places]


def named(places: list[dict], english: dict[str, dict[str, str]]) -> list[dict]:
    result = []
    for place in places:
        entry = english.get(place["id"])
        fits = entry is not None and entry["name_ja"] == place["name_ja"]
        result.append(place | {"name_en": entry["name_en"]} if fits else place)
    return result

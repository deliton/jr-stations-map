import json
from pathlib import Path

RULES = Path(__file__).with_name("place_rules.json")
FIELDS = ("founded",)


class PlaceRulesError(RuntimeError):
    pass


def sourced(kind: str, rules: dict[str, dict]) -> None:
    for item, rule in rules.items():
        if not rule.get("source", "").startswith("https://"):
            raise PlaceRulesError(f"{kind} for {item} has no source")


def load(path: Path = RULES) -> dict[str, dict[str, dict]]:
    raw = {"corrections": {}, "left_out": {}} | json.loads(path.read_text(encoding="utf-8"))
    sourced("correction", raw["corrections"])
    sourced("omission", raw["left_out"])
    for item, rule in raw["corrections"].items():
        if not set(rule) - {"name_ja", "source"} <= set(FIELDS):
            raise PlaceRulesError(f"correction for {item} changes a field that cannot be corrected")
    return raw


def corrected(place: dict, rule: dict | None) -> dict:
    if rule is None:
        return place
    return place | {field: rule[field] for field in FIELDS if field in rule} | {"founded_source": rule["source"]}


def apply(places: list[dict], corrections: dict[str, dict]) -> list[dict]:
    return [corrected(place, corrections.get(place["id"])) for place in places]

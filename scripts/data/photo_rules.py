import json
from pathlib import Path

RULES = Path(__file__).with_name("photo_rules.json")
FIELDS = {"name_ja", "add", "drop", "why"}


class PhotoRulesError(RuntimeError):
    pass


def checked(owner_id: str, rule: dict) -> dict:
    if not rule.get("why") or not rule.get("name_ja"):
        raise PhotoRulesError(f"photo rule for {owner_id} needs name_ja and why")
    if not set(rule) <= FIELDS or not (rule.get("add") or rule.get("drop")):
        raise PhotoRulesError(f"photo rule for {owner_id} must add or drop files and nothing else")
    if set(rule.get("add", [])) & set(rule.get("drop", [])):
        raise PhotoRulesError(f"photo rule for {owner_id} adds and drops the same file")
    return rule


def load(path: Path = RULES) -> dict[str, dict]:
    raw = json.loads(path.read_text(encoding="utf-8"))
    return {owner_id: checked(owner_id, rule) for owner_id, rule in raw["photos"].items()}


def ruled(owner: dict, rule: dict | None) -> dict:
    if rule is None:
        return owner
    dropped = rule.get("drop", [])
    photo = None if owner.get("photo") in dropped else owner.get("photo")
    return owner | {"photo": photo, "added_photos": rule.get("add", []), "dropped_photos": dropped}


def apply(owners: list[dict], rules: dict[str, dict]) -> list[dict]:
    return [ruled(owner, rules.get(owner["id"])) for owner in owners]

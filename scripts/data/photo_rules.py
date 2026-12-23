import argparse
import json
import sys
from pathlib import Path

import commons
import dataset
import gallery

RULES = Path(__file__).with_name("photo_rules.json")
FIELDS = {"name_ja", "add", "drop", "why"}
KINDS = {"photos": gallery.STATION, "place_photos": gallery.PLACE}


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


def renewed(owner_id: str, rows: list[dict], rule: dict, found: dict[str, dict], count: int) -> list[dict]:
    known = {row["file"]: {key: row[key] for key in row if key not in ("owner_id", "position")} for row in rows}
    names = [row["file"] for row in rows if row["file"] not in rule.get("drop", [])]
    ordered = list(dict.fromkeys(names[:1] + rule.get("add", []) + names[1:]))
    return gallery.rows(owner_id, ordered, known | found, count)


def update(owners: list[str], rows: list[dict], rules: dict[str, dict], found: dict[str, dict], count: int) -> list:
    by_owner: dict[str, list[dict]] = {}
    for row in rows:
        by_owner.setdefault(row["owner_id"], []).append(row)
    result = []
    for owner_id in owners:
        own, rule = by_owner.get(owner_id, []), rules.get(owner_id)
        result += renewed(owner_id, own, rule, found, count) if rule else own
    return result


def main(argv: list[str] | None = None, request=None) -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--data", type=Path, default=Path("data"))
    args = parser.parse_args(argv)
    rules = load()
    added = [name for rule in rules.values() for name in rule.get("add", [])]
    found = commons.fetch_photos(added, request or commons.throttled)
    data = dataset.load(args.data)
    for table, owners in (("photos", "stations"), ("place_photos", "places")):
        identifiers = [owner["id"] for owner in data[owners]]
        dataset.write(args.data, table, update(identifiers, data[table], rules, found, KINDS[table].count))
    missing = sorted(set(added) - set(found))
    print(f"{len(rules)} rules, {len(found)} added photos have a free license, missing: {missing}")
    return 0


if __name__ == "__main__":
    sys.exit(main())

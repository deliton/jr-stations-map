import argparse
import collections
import sys
from pathlib import Path

import commons
import dataset
import gallery
import photo_rules

KINDS = {"photos": gallery.STATION, "place_photos": gallery.PLACE}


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


def recounted(data: dict) -> dict[str, dict[str, int]]:
    pictured = collections.Counter(photo["owner_id"] for photo in data["photos"])
    result = {}
    for operator, counts in data["coverage"].items():
        own = [pictured[row["id"]] for row in data["stations"] if operator in ("all", *row["operators"])]
        result[operator] = counts | {"photo": sum(1 for count in own if count), "photos": sum(own)}
    return result


def main(argv: list[str] | None = None, request=None) -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--data", type=Path, default=Path("data"))
    args = parser.parse_args(argv)
    rules = photo_rules.load()
    added = [name for rule in rules.values() for name in rule.get("add", [])]
    found = commons.fetch_photos(added, request or commons.throttled)
    data = dataset.load(args.data)
    for table, owners in (("photos", "stations"), ("place_photos", "places")):
        identifiers = [owner["id"] for owner in data[owners]]
        dataset.write(args.data, table, update(identifiers, data[table], rules, found, KINDS[table].count))
    dataset.write(args.data, "coverage", recounted(dataset.load(args.data)))
    missing = sorted(set(added) - set(found))
    print(f"{len(rules)} rules, {len(found)} added photos have a free license, missing: {missing}")
    return 0


if __name__ == "__main__":
    sys.exit(main())

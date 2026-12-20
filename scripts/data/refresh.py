import argparse
import json
import datetime
import os
import sys
from pathlib import Path

import build_db
import commons
import dataset
import diff
import mlit
import wikidata
import wikidata_lines
from web import request_json

COVERAGE_FIELDS = {
    "coordinates": lambda s: s["lat"] is not None,
    "name_en": lambda s: bool(s["name_en"]),
    "kana": lambda s: bool(s["name_kana"]),
    "codes": lambda s: bool(s["codes"]),
    "opened_on": lambda s: bool(s["opened_on"]),
    "adjacent": lambda s: s["adjacent_count"] > 0,
    "part_of_other": lambda s: s["parent_id"] is not None,
    "shown": lambda s: s["status"] == "open" and s["parent_id"] is None and s["lat"] is not None,
}


def photo_rows(stations: list[dict], found: dict[str, dict]) -> list[dict]:
    rows = []
    for station in stations:
        photo = found.get(station["photo"] or "")
        if photo:
            rows.append({**photo, "owner_id": station["id"], "position": 0})
    return rows


def counts(stations: list[dict], with_photo: set[str]) -> dict[str, int]:
    result = {"stations": len(stations), "open": sum(s["status"] == "open" for s in stations)}
    for name, test in COVERAGE_FIELDS.items():
        result[name] = sum(1 for s in stations if test(s))
    result["photo"] = sum(1 for s in stations if s["id"] in with_photo)
    return result


def coverage(operators: list[dict], stations: list[dict], photos: list[dict]) -> dict[str, dict[str, int]]:
    with_photo = {p["owner_id"] for p in photos}
    result = {}
    for operator in operators:
        result[operator["id"]] = counts([s for s in stations if operator["id"] in s["operators"]], with_photo)
    result["all"] = counts(stations, with_photo)
    return result


def collect(request=None) -> dict:
    options = {"request": request} if request else {}
    operators, stations = wikidata.fetch(**options)
    qids = {operator["id"]: operator["qid"] for operator in operators}
    raw = wikidata_lines.fetch(qids, {s["id"] for s in stations}, request or request_json)
    found = commons.fetch_photos([s["photo"] for s in stations if s["photo"]], **options)
    photos = photo_rows(stations, found)
    return {
        "operators": operators,
        "stations": stations,
        "photos": photos,
        **raw,
        "coverage": coverage(operators, stations, photos),
    }


def save(data_dir: Path, new: dict, today: str) -> None:
    for name in (*dataset.TABLES, "coverage"):
        dataset.write(data_dir, name, new[name])
    dataset.write(data_dir, "meta", {"fetched_on": today, "sources": ["wikidata", "wikimedia-commons"]})


def notices(coverage_counts: dict[str, dict[str, int]]) -> list[str]:
    return [
        f"::notice title=Wikidata {operator}::"
        + ", ".join(f"{name} {value}" for name, value in sorted(numbers.items()))
        for operator, numbers in coverage_counts.items()
    ]


def pr_body(report: str, today: str) -> str:
    return "\n".join(
        [
            "## Before",
            "",
            "`data/` and the bundled database hold the previous monthly snapshot.",
            "",
            "## After",
            "",
            f"`data/` and the bundled database hold the Wikidata and Commons snapshot of {today}.",
            "",
            "## How",
            "",
            "Opened by the Data refresh workflow. Changes by station ID:",
            "",
            report.replace("## Data refresh", "").strip(),
            "",
            "## Verification",
            "",
            "- `python scripts/data/refresh.py` ran against Wikidata and Wikimedia Commons in the workflow",
            "- the Quality gate rebuilds the database from `data/` and compares it",
            "",
            "## Not verified",
            "",
            "- the source edits themselves: review the changed stations before merging",
            "",
        ]
    )


def write_output(changed: bool) -> None:
    path = os.environ.get("GITHUB_OUTPUT")
    if path:
        with open(path, "a", encoding="utf-8") as output:
            output.write(f"changed={'true' if changed else 'false'}\n")


def refresh(data_dir: Path, database: Path, today: str, new: dict) -> tuple[bool, str]:
    old = dataset.load(data_dir)
    results = {name: diff.compare(old[name], new[name]) for name in dataset.TABLES}
    changed = any(not changes.empty for changes in results.values())
    if changed:
        save(data_dir, new, today)
        build_db.build(data_dir, database)
    return changed, diff.report(old, new, results)


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--data", type=Path, default=Path("data"))
    parser.add_argument("--database", type=Path, required=True)
    parser.add_argument("--report", type=Path, required=True)
    parser.add_argument("--pr-body", type=Path)
    parser.add_argument("--today", default=datetime.datetime.now(datetime.UTC).date().isoformat())
    args = parser.parse_args(argv)
    new = collect()
    edition, content = mlit.latest(int(args.today[:4]))
    sections = mlit.jr_sections(content)
    names: dict[str, int] = {}
    for section in sections:
        label = f"{section['operator']} {'S' if section['shinkansen'] else 'C'} {section['name']}"
        names[label] = names.get(label, 0) + 1
    print(f"MLIT {edition}: {len(content)} bytes, {len(sections)} JR sections")
    print(json.dumps(names, ensure_ascii=False, sort_keys=True))
    changed, text = refresh(args.data, args.database, args.today, new)
    args.report.parent.mkdir(parents=True, exist_ok=True)
    args.report.write_text(text + "\n", encoding="utf-8")
    if args.pr_body:
        args.pr_body.write_text(pr_body(text, args.today), encoding="utf-8")
    print("\n".join(notices(new["coverage"])))
    print(text)
    write_output(changed)
    return 0


if __name__ == "__main__":
    sys.exit(main())

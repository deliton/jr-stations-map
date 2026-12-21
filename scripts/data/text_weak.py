import argparse
import json
import sys
from pathlib import Path

WEIGHTS = {
    "no_source": 10,
    "no_about": 4,
    "review": 4,
    "no_timeline": 3,
    "english_missing": 1,
    "dropped": 1,
}
TEXT_KINDS = ("timeline", "places", "glossary", "highlights")


def english_missing(record: dict) -> int:
    about = record.get("about")
    count = 1 if about and about.get("ja") and not about.get("en") else 0
    for kind in TEXT_KINDS:
        count += sum(1 for item in record.get(kind, []) if item.get("ja") and not item.get("en"))
    return count


def problems(record: dict) -> dict[str, int]:
    found = {
        "no_source": int(record.get("status") == "no-source"),
        "no_about": int("about" in record and not record.get("about") and record.get("status") == "ai"),
        "review": len(record.get("review", [])),
        "no_timeline": int(record.get("status") == "ai" and not record.get("timeline")),
        "english_missing": english_missing(record),
        "dropped": len(record.get("dropped", [])),
    }
    return {name: count for name, count in found.items() if count}


def score(found: dict[str, int]) -> int:
    return sum(WEIGHTS[name] * count for name, count in found.items())


def rows(folder: Path) -> list[dict]:
    found = []
    for kind in ("stations", "towns"):
        for path in sorted((folder / kind).glob("*.json")):
            record = json.loads(path.read_text(encoding="utf-8"))
            issues = problems(record)
            if issues:
                ident = record.get("station_id") or record.get("town_id")
                found.append({"kind": kind[:-1], "id": ident, "name": record["name_ja"], "issues": issues})
    return sorted(found, key=lambda row: (-score(row["issues"]), row["id"]))


def report(found: list[dict], limit: int) -> str:
    shown = found[:limit]
    lines = [
        "## Weakest station text",
        "",
        "| Score | Kind | Name | Problems |",
        "| --- | --- | --- | --- |",
        *(
            f"| {score(row['issues'])} | {row['kind']} | {row['name']} ({row['id']}) | "
            + ", ".join(f"{name} {count}" for name, count in row["issues"].items())
            + " |"
            for row in shown
        ),
        "",
        "Stations to re-run: " + " ".join(row["id"] for row in shown if row["kind"] == "station"),
    ]
    return "\n".join(lines) + "\n"


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--text", type=Path, default=Path("data/text"))
    parser.add_argument("--limit", type=int, default=50)
    args = parser.parse_args(argv)
    print(report(rows(args.text), args.limit))
    return 0


if __name__ == "__main__":
    sys.exit(main())

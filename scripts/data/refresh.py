import argparse
import collections
import datetime
import os
import sys
import time
from pathlib import Path

import build_db
import commons
import dataset
import diff
import gallery
import history
import line_rules
import lines
import missing
import mlit
import n03
import other_names
import photo_rules
import places
import popular
import romaji
import service
import shapes
import station_rules
import tracks
import transfers
import wikidata
import wikidata_lines
from web import request_json

COVERAGE_FIELDS = {
    "coordinates": lambda s: s["lat"] is not None,
    "name_en": lambda s: bool(s["name_en"]),
    "kana": lambda s: bool(s["name_kana"]),
    "numbers": lambda s: bool(s["station_numbers"]),
    "telegraph": lambda s: s["telegraph_code"] is not None,
    "opened_on": lambda s: bool(s["opened_on"]),
    "part_of_other": lambda s: s["parent_id"] is not None,
    "shown": lambda s: is_shown(s),
    "prefecture": lambda s: s["prefecture_ja"] is not None,
    "city": lambda s: s["city_ja"] is not None,
    "romaji": lambda s: s["name_romaji"] is not None,
    "position_from_n02": lambda s: s["position"] == "mlit-n02",
}


def is_shown(station: dict) -> bool:
    in_service = station["status"] == "open" and not line_rules.is_signal(station) and service.is_passenger(station)
    return in_service and station["parent_id"] is None and station["lat"] is not None


def photo_rows(stations: list[dict], found: dict[str, dict]) -> list[dict]:
    rows = []
    for station in stations:
        photo = found.get(station["photo"] or "")
        if photo:
            rows.append({**photo, "owner_id": station["id"], "position": 0})
    return rows


def station_photos(stations: list[dict], request=None, previous: list[dict] = ()) -> list[dict]:
    hidden = [station for station in stations if not is_shown(station)]
    found = commons.fetch_photos(
        [station["photo"] for station in hidden if station["photo"]], request or commons.throttled
    )
    shown_stations = photo_rules.apply([station for station in stations if is_shown(station)], photo_rules.load())
    shown = gallery.collect(shown_stations, gallery.STATION, request, previous)
    by_owner: dict[str, list[dict]] = {}
    for row in photo_rows(hidden, found) + shown:
        by_owner.setdefault(row["owner_id"], []).append(row)
    return [row for station in stations for row in by_owner.get(station["id"], [])]


def counts(
    stations: list[dict], with_photo: dict[str, int], on_line: set[str], with_others: set[str]
) -> dict[str, int]:
    result = {"stations": len(stations), "open": sum(s["status"] == "open" for s in stations)}
    for name, test in COVERAGE_FIELDS.items():
        result[name] = sum(1 for s in stations if test(s))
    result["photo"] = sum(1 for s in stations if s["id"] in with_photo)
    result["photos"] = sum(with_photo.get(s["id"], 0) for s in stations)
    result["shown_on_a_line"] = sum(1 for s in stations if is_shown(s) and s["id"] in on_line)
    result["shown_with_other_lines"] = sum(1 for s in stations if is_shown(s) and s["id"] in with_others)
    return result


def line_counts(lines_of_operator: list[dict], shaped: set[str]) -> dict[str, int]:
    return {
        "lines": len(lines_of_operator),
        "lines_in_one_piece": sum(1 for line in lines_of_operator if lines.pieces(line) == 1),
        "lines_with_shape": sum(1 for line in lines_of_operator if line["id"] in shaped),
        "popular_lines": sum(1 for line in lines_of_operator if line["name_kind"] == "popular"),
    }


def on_foot(row: dict) -> bool:
    return not row["stops"] and row["walk_min"] is not None


def place_counts(stations: list[dict], links: list[dict], categories: dict[str, str]) -> dict[str, int]:
    shown = {s["id"] for s in stations if is_shown(s)}
    linked = {row["station_id"] for row in links} & shown
    result = {"shown_with_places": len(linked)}
    for category in ("food", "view"):
        near = {row["station_id"] for row in links if categories[row["place_id"]] == category and on_foot(row)}
        result[f"shown_with_{category}_walk"] = len(near & shown)
    return result


def with_places(new: dict, request, previous: list[dict], areas: places.Areas | None = None) -> dict:
    shown = [station for station in new["stations"] if is_shown(station)]
    return new | places.collect(shown, new["lines"], request, previous, areas)


def coverage(new: dict) -> dict[str, dict[str, int]]:
    with_photo = collections.Counter(p["owner_id"] for p in new["photos"])
    with_others = {row["station"] for row in new["other_lines"]}
    shaped = {shape["line"] for shape in new["line_shapes"]}
    categories = {place["id"]: place["category"] for place in new["places"]}
    result = {}
    for operator in [o["id"] for o in new["operators"]] + ["all"]:
        own = [line for line in new["lines"] if operator in ("all", line["operator"])]
        on_line = {row["station"] for line in own for row in line["stations"]}
        stations = [s for s in new["stations"] if operator in ("all", *s["operators"])]
        result[operator] = counts(stations, with_photo, on_line, with_others) | line_counts(own, shaped)
        result[operator] |= place_counts(stations, new["station_places"], categories)
    return result


def with_place(stations: list[dict], admin_rows: list[dict], names: dict[str, list[dict]]) -> list[dict]:
    places = n03.by_station(admin_rows, names)
    empty = {"prefecture_ja": None, "prefecture_en": None, "city_ja": None, "city_en": None}
    return [{**s, **places.get(s["id"], empty), "name_romaji": romaji.romanize(s["name_kana"])} for s in stations]


def timed(locate: n03.Locate, clock=time.monotonic) -> n03.Locate:
    def run(points: dict[str, tuple[float, float]]) -> list[dict]:
        start = clock()
        rows = locate(points)
        print(
            f"::notice title=MLIT N03::{len(rows)} of {len(points)} stations placed in {clock() - start:.0f} s",
            flush=True,
        )
        return rows

    return run


def located(stations: list[dict], locate: n03.Locate | None) -> list[dict]:
    points = {s["id"]: (s["lat"], s["lon"]) for s in stations if s["lat"] is not None}
    return locate(points) if locate else []


def collect(
    sections: list[dict],
    others: list[dict] = (),
    request=None,
    features: list[dict] = (),
    locate=None,
    *,
    previous: dict | None = None,
    land=None,
) -> dict:
    previous = previous or {}
    options = {"request": request} if request else {}
    operators, stations = wikidata.fetch(**options)
    qids = {operator["id"]: operator["qid"] for operator in operators}
    fixes = station_rules.load()
    stations = missing.add(stations, list(features), set(qids.values()), request or request_json)
    stations = station_rules.corrected(stations, fixes)
    stations = station_rules.with_buses(service.mark(stations, list(features), request or request_json), fixes["brt"])
    definitions = popular.load()
    named = {definition["qid"] for definition in definitions if definition.get("qid")}
    raw = wikidata_lines.fetch(qids, {s["id"] for s in stations}, request or request_json, named)
    known = {s["id"] for s in stations}
    codes = station_rules.without_numbers(raw["codes"], fixes["wrong_numbers"])
    raw["codes"] = station_rules.with_numbers(codes, fixes["numbers"], known)
    raw["interchanges"] = station_rules.with_interchanges(raw["interchanges"], fixes["interchanges"], known)
    raw["admin"] = located(stations, locate)
    names = n03.fetch_names(request or request_json) if raw["admin"] else {}
    stations = with_place(lines.with_codes(stations, raw["codes"]), raw["admin"], names)
    photos = station_photos(stations, request, previous.get("photos", []))
    new = {"operators": operators, "stations": stations, "photos": photos, **raw}
    known = {s["id"] for s in stations}
    moved = history.redirects(popular.endpoints(definitions) - known, request or request_json)
    new["lines"], new["popular_missing"] = lines.derive(
        new, popular.follow(definitions, moved), sections, features, line_rules.load()
    )
    coords = {s["id"]: (s["lat"], s["lon"]) for s in stations}
    new["line_shapes"] = shapes.match(new["lines"], sections, coords)
    new |= tracks.derive(new["lines"], stations, sections, list(features))
    found = transfers.other_lines(stations, list(others), new["interchanges"])
    new["other_lines"] = other_names.named(found, other_names.fetch(request or request_json))
    around = places.Areas(land, lambda points: n03.by_station(locate(points), names)) if locate else None
    new = with_places(new, request, previous.get("place_photos", []), around)
    new["coverage"] = coverage(new)
    return new


def save(data_dir: Path, new: dict, today: str, edition: str) -> None:
    for name in (*dataset.TABLES, "coverage"):
        dataset.write(data_dir, name, new[name])
    sources = ["wikidata", "wikimedia-commons", "mlit-n02", "mlit-n03", "openstreetmap", "wikipedia-ja"]
    meta = {"fetched_on": today, "sources": sources, "mlit_edition": edition}
    meta["mlit_areas_edition"] = new.get("areas_edition")
    dataset.write(data_dir, "meta", meta)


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
            "`data/` and the bundled database hold the Wikidata, Commons, MLIT N02, MLIT N03, OpenStreetMap "
            f"and Japanese Wikipedia snapshot of {today}.",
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


def refresh(data_dir: Path, database: Path, today: str, new: dict, edition: str) -> tuple[bool, str]:
    old = dataset.load(data_dir)
    results = {name: diff.compare(old[name], new[name]) for name in dataset.TABLES}
    changed = any(not changes.empty for changes in results.values())
    if changed:
        save(data_dir, new, today, edition)
        build_db.build(data_dir, database)
    return changed, diff.report(old, new, results)


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--data", type=Path, default=Path("data"))
    parser.add_argument("--database", type=Path, required=True)
    parser.add_argument("--report", type=Path, required=True)
    parser.add_argument("--pr-body", type=Path)
    parser.add_argument("--today", default=datetime.datetime.now(datetime.UTC).date().isoformat())
    parser.add_argument("--max-loss", type=float, default=history.MAX_LOSS)
    args = parser.parse_args(argv)
    edition, content = mlit.latest(int(args.today[:4]))
    areas = n03.Areas(int(args.today[:4]))
    features = mlit.jr_stations(content)
    loaded = dataset.load(args.data)
    sections, others = mlit.jr_sections(content), mlit.other_stations(content)
    new = collect(sections, others, features=features, locate=timed(areas.locate), previous=loaded, land=areas.archives)
    old = loaded["stations"]
    new["stations"] = history.carry(old, new, args.today, request_json, args.max_loss)
    new["areas_edition"] = areas.name
    changed, text = refresh(args.data, args.database, args.today, new, edition)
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

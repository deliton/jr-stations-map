import argparse
import sqlite3
import sys
import tempfile
from pathlib import Path

import captions
import dataset
import line_checks
import line_rules
import places_db
import search_db
import service
import text_db

SCHEMA = Path(__file__).with_name("schema.sql")
SCHEMA_VERSION = 10
SKIPPED_TABLES = ("sqlite_", *search_db.TABLES)

STATION_COLUMNS = (
    "id",
    "name_ja",
    "name_kana",
    "name_en",
    "name_romaji",
    "lat",
    "lon",
    "prefecture_ja",
    "prefecture_en",
    "city_ja",
    "city_en",
    "station_numbers",
    "telegraph_code",
    "other_codes",
    "opened_on",
    "commons_category",
    "parent_id",
    "use_state",
    "status",
    "missing_since",
    "replaced_by",
    "source",
    "license",
)
PHOTO_COLUMNS = (
    "id",
    "owner_type",
    "owner_id",
    "position",
    "caption_ja",
    "caption_en",
    "url_960",
    "url_1920",
    "width",
    "height",
    "author",
    "author_url",
    "license",
    "license_url",
    "source_url",
    "checked_at",
)


def insert(connection: sqlite3.Connection, table: str, columns: tuple[str, ...], rows: list[tuple]) -> None:
    marks = ", ".join("?" for _ in columns)
    connection.executemany(f"INSERT INTO {table} ({', '.join(columns)}) VALUES ({marks})", rows)


def station_row(station: dict) -> tuple:
    return (
        station["id"],
        station["name_ja"],
        station["name_kana"],
        station["name_en"],
        station["name_romaji"],
        station["lat"],
        station["lon"],
        station["prefecture_ja"],
        station["prefecture_en"],
        station["city_ja"],
        station["city_en"],
        " ".join(station["station_numbers"]) or None,
        station["telegraph_code"],
        " ".join(station["other_codes"]) or None,
        station["opened_on"],
        station["commons_category"],
        station["parent_id"],
        station["use_state"],
        station["status"],
        station.get("missing_since"),
        station.get("replaced_by"),
        "wikidata",
        dataset.STATION_LICENSE,
    )


def photo_row(photo: dict, checked_at: str, owner_type: str = "station") -> tuple:
    return (
        photo["file"],
        owner_type,
        photo["owner_id"],
        photo["position"],
        captions.japanese(photo["caption_ja"]),
        captions.plain(photo["caption_en"]),
        photo["url_960"],
        photo["url_1920"],
        photo["width"],
        photo["height"],
        photo["author"],
        photo["author_url"],
        photo["license"],
        photo["license_url"],
        photo["source_url"],
        checked_at,
    )


def line_rows(data: dict) -> list[tuple]:
    return [
        (
            line["id"],
            line["operator"],
            line["name_kind"],
            line["official_ja"],
            line["name_ja"],
            line["name_en"],
            line["kind"],
            line["color"],
            line.get("symbol"),
            line["toward_start_ja"],
            line["toward_start_en"],
            line["toward_end_ja"],
            line["toward_end_en"],
            line["qid"],
        )
        for line in data["lines"]
    ]


def line_station_rows(data: dict) -> list[tuple]:
    return [
        (line["id"], row["station"], row["seq"], row["code"], row["branch"], row.get("covered_by"))
        for line in data["lines"]
        for row in line["stations"]
    ]


def line_branch_rows(data: dict) -> list[tuple]:
    return [
        (line["id"], branch["id"], branch["from"], branch["to"])
        for line in data["lines"]
        for branch in line["branches"]
    ]


def other_line_rows(data: dict) -> list[tuple]:
    return [
        (row["station"], row["operator_ja"], row.get("operator_en"), row["line_ja"], row.get("line_en"))
        for row in data["other_lines"]
    ]


def line_section_rows(data: dict) -> list[tuple]:
    return [
        (line["id"], section["seq"], section["line"], section["from"], section["to"])
        for line in data["lines"]
        for section in line["sections"]
    ]


def line_shape_rows(data: dict) -> list[tuple]:
    edition = data["meta"].get("mlit_edition", "")
    return [
        (shape["line"], shape["zoom"], " ".join(shape["polylines"]), shape["match"], f"mlit-{edition}", "CC-BY-4.0")
        for shape in data["line_shapes"]
    ]


def line_track_rows(data: dict) -> list[tuple]:
    edition = data["meta"].get("mlit_edition", "")
    return [
        (row["line"], row["level"], *row["box"], row["polyline"], row["lanes"], f"mlit-{edition}", "CC-BY-4.0")
        for row in data["line_tracks"]
    ]


def station_pin_rows(data: dict) -> list[tuple]:
    kept = {station["id"] for station in data["stations"]}
    return [(row["id"], row["lat"], row["lon"], row["link"]) for row in data["station_pins"] if row["id"] in kept]


def meta_rows(data: dict) -> list[tuple[str, str]]:
    meta = data["meta"]
    return [
        ("schema_version", str(SCHEMA_VERSION)),
        ("fetched_on", meta.get("fetched_on", "")),
        ("operator_count", str(len(data["operators"]))),
        ("station_count", str(len(data["stations"]))),
        ("photo_count", str(len(data["photos"]))),
        ("place_count", str(len(data["places"]))),
        ("line_count", str(len(data["lines"]))),
        ("mlit_edition", meta.get("mlit_edition", "")),
        ("mlit_areas_edition", meta.get("mlit_areas_edition") or ""),
        ("attribution", dataset.ATTRIBUTION),
    ]


def fill_line_stations(connection: sqlite3.Connection, data: dict) -> None:
    station_columns = ("line_id", "station_id", "seq", "station_code", "branch", "covered_by")
    insert(connection, "line_station", station_columns, line_station_rows(data))
    branch_columns = ("line_id", "id", "from_station_id", "to_station_id")
    insert(connection, "line_branch", branch_columns, line_branch_rows(data))


def fill(connection: sqlite3.Connection, data: dict) -> None:
    operators = [(o["id"], o["qid"], o["name_ja"], o["name_en"], o["is_jr"]) for o in data["operators"]]
    insert(connection, "operator", ("id", "qid", "name_ja", "name_en", "is_jr"), operators)
    insert(connection, "station", STATION_COLUMNS, [station_row(s) for s in data["stations"]])
    links = [(s["id"], operator) for s in data["stations"] for operator in s["operators"]]
    insert(connection, "station_operator", ("station_id", "operator_id"), links)
    checked_at = data["meta"].get("fetched_on", "")
    insert(connection, "photo", PHOTO_COLUMNS, [photo_row(p, checked_at) for p in data["photos"]])
    line_columns = (
        "id",
        "operator_id",
        "name_kind",
        "official_line_ja",
        "name_ja",
        "name_en",
        "kind",
        "color",
        "symbol",
        "toward_start_ja",
        "toward_start_en",
        "toward_end_ja",
        "toward_end_en",
        "qid",
    )
    insert(connection, "line", line_columns, line_rows(data))
    fill_line_stations(connection, data)
    other_columns = ("station_id", "operator_name_ja", "operator_name_en", "line_name_ja", "line_name_en")
    insert(connection, "station_other_line", other_columns, other_line_rows(data))
    section_columns = ("line_id", "seq", "official_line_id", "from_station_id", "to_station_id")
    insert(connection, "line_section", section_columns, line_section_rows(data))
    shape_columns = ("line_id", "zoom", "polyline", "match", "source", "license")
    insert(connection, "line_shape", shape_columns, line_shape_rows(data))
    track_columns = ("line_id", "level", "south", "north", "west", "east", "polyline", "lanes", "source", "license")
    insert(connection, "line_track", track_columns, line_track_rows(data))
    insert(connection, "station_pin", ("station_id", "lat", "lon", "link"), station_pin_rows(data))
    insert(connection, "dataset_meta", ("key", "value"), meta_rows(data))
    fill_places(connection, data, checked_at)
    search_db.fill(connection, data, insert)


def fill_places(connection: sqlite3.Connection, data: dict, checked_at: str) -> None:
    tables = places_db.rows(data)
    insert(connection, "place", places_db.PLACE_COLUMNS, tables["place"])
    insert(connection, "station_place", places_db.LINK_COLUMNS, tables["station_place"])
    insert(connection, "photo", PHOTO_COLUMNS, [photo_row(p, checked_at, "place") for p in data["place_photos"]])


def passenger_stations(data: dict) -> dict:
    signals = {
        station["id"]
        for station in data["stations"]
        if line_rules.is_signal(station) or not service.is_passenger(station)
    }
    return {
        **data,
        "stations": [station for station in data["stations"] if station["id"] not in signals],
        "photos": [photo for photo in data["photos"] if photo["owner_id"] not in signals],
        "other_lines": [row for row in data["other_lines"] if row["station"] not in signals],
    }


def build(data_dir: Path, database: Path) -> None:
    database.parent.mkdir(parents=True, exist_ok=True)
    database.unlink(missing_ok=True)
    connection = sqlite3.connect(database)
    try:
        connection.executescript(SCHEMA.read_text(encoding="utf-8"))
        data = passenger_stations(dataset.load(data_dir))
        fill(connection, data)
        text_db.fill(connection, data_dir, {station["id"]: station["parent_id"] for station in data["stations"]})
        connection.commit()
        connection.execute("VACUUM")
    finally:
        connection.close()


def snapshot(database: Path) -> dict[str, list]:
    connection = sqlite3.connect(f"file:{database}?mode=ro", uri=True)
    try:
        tables = connection.execute("SELECT name, sql FROM sqlite_master ORDER BY type, name").fetchall()
        result: dict[str, list] = {"schema": tables}
        for (name,) in connection.execute("SELECT name FROM sqlite_master WHERE type = 'table' ORDER BY name"):
            if not name.startswith(SKIPPED_TABLES):
                result[name] = sorted(connection.execute(f"SELECT * FROM {name}").fetchall(), key=repr)
        result.update(search_db.snapshot(connection))
        result["user_version"] = connection.execute("PRAGMA user_version").fetchall()
        return result
    finally:
        connection.close()


def differences(expected: dict[str, list], actual: dict[str, list]) -> list[str]:
    names = sorted(set(expected) | set(actual))
    return [name for name in names if expected.get(name) != actual.get(name)]


def check(data_dir: Path, database: Path) -> list[str]:
    if not database.exists():
        return [f"{database} does not exist"]
    with tempfile.TemporaryDirectory() as folder:
        fresh = Path(folder) / "fresh.sqlite"
        build(data_dir, fresh)
        drifted = differences(snapshot(fresh), snapshot(database))
        return [f"{database}: {name} differs from data/" for name in drifted] + line_problems(fresh)


def line_problems(database: Path) -> list[str]:
    connection = sqlite3.connect(f"file:{database}?mode=ro", uri=True)
    try:
        return line_checks.problems(connection)
    finally:
        connection.close()


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--data", type=Path, default=Path("data"))
    parser.add_argument("--database", type=Path, required=True)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args(argv)
    if not args.check:
        build(args.data, args.database)
        print(f"built {args.database}")
        return 0
    errors = check(args.data, args.database)
    for error in errors:
        print(f"error: {error}", file=sys.stderr)
    if not errors:
        print(f"{args.database} matches {args.data}/")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())

import json
import sqlite3
from pathlib import Path

TOWN_COLUMNS = ("id", "name_ja", "name_en", "source_url", "history_url", "revision", "license")
SOURCE_COLUMNS = (
    "owner_type",
    "owner_id",
    "source_id",
    "title",
    "url",
    "history_url",
    "revision",
    "revision_time",
    "license",
    "license_url",
    "notice_id",
)
EVENT_COLUMNS = ("seq", "year", "body_ja", "body_en", "source_id")
TERM_COLUMNS = ("station_id", "seq", "term_ja", "term_reading", "term_en", "body_ja", "body_en", "source_id")


def insert(connection: sqlite3.Connection, table: str, columns: tuple[str, ...], rows: list[tuple]) -> None:
    marks = ", ".join("?" for _ in columns)
    connection.executemany(f"INSERT INTO {table} ({', '.join(columns)}) VALUES ({marks})", rows)


def text_records(data_dir: Path, kind: str) -> list[dict]:
    folder = data_dir / "text" / kind
    records = [json.loads(path.read_text(encoding="utf-8")) for path in sorted(folder.glob("*.json"))]
    return [record for record in records if record.get("status") == "ai"]


def town_rows(towns: list[dict]) -> list[tuple]:
    return [
        (
            town["town_id"],
            town["name_ja"],
            town.get("name_en"),
            town["sources"][0]["url"],
            town["sources"][0]["history_url"],
            town["sources"][0]["revision"],
            town["sources"][0]["license"],
        )
        for town in towns
    ]


def event_rows(owner_id: str, events: list[dict]) -> list[tuple]:
    return [
        (owner_id, seq, event["year"], event["ja"], event.get("en"), event["source"])
        for seq, event in enumerate(events)
    ]


def highlight_rows(town: dict) -> list[tuple]:
    return [
        (town["town_id"], seq, item["ja"], item.get("en"), item["source"])
        for seq, item in enumerate(town["highlights"])
    ]


def term_rows(station: dict) -> list[tuple]:
    return [
        (
            station["station_id"],
            seq,
            term["term_ja"],
            term.get("reading"),
            term.get("term_en"),
            term["ja"],
            term.get("en"),
            term["source"],
        )
        for seq, term in enumerate(station["glossary"])
    ]


def about_rows(stations: list[dict]) -> list[tuple]:
    return [
        (station["about"]["ja"], station["about"].get("en"), station["station_id"])
        for station in stations
        if station.get("about") and station["about"].get("ja")
    ]


class Notices:
    def __init__(self) -> None:
        self.ids: dict[tuple, int] = {}

    def id_for(self, notice: dict) -> int:
        key = (notice["ja"], notice.get("en"))
        return self.ids.setdefault(key, len(self.ids) + 1)

    def rows(self) -> list[tuple]:
        return [(number, ja, en) for (ja, en), number in self.ids.items()]


def source_rows(owner_type: str, owner_id: str, record: dict, notices: Notices) -> list[tuple]:
    notice_id = notices.id_for(record["notice"])
    return [
        (
            owner_type,
            owner_id,
            source["id"],
            source["title"],
            source["url"],
            source["history_url"],
            source["revision"],
            source.get("revision_time"),
            source["license"],
            source["license_url"],
            notice_id,
        )
        for source in record["sources"]
    ]


def fill_towns(connection: sqlite3.Connection, towns: list[dict], notices: Notices) -> None:
    insert(connection, "town", TOWN_COLUMNS, town_rows(towns))
    events = [row for town in towns for row in event_rows(town["town_id"], town["timeline"])]
    insert(connection, "town_event", ("town_id", *EVENT_COLUMNS), events)
    highlights = [row for town in towns for row in highlight_rows(town)]
    insert(connection, "town_highlight", ("town_id", "seq", "body_ja", "body_en", "source_id"), highlights)
    sources = [row for town in towns for row in source_rows("town", town["town_id"], town, notices)]
    insert(connection, "text_source", SOURCE_COLUMNS, sources)


def town_links(records: list[dict], town_ids: set[str], parents: dict[str, str | None]) -> list[tuple]:
    own = {r["station_id"]: r["town"] for r in records if r.get("town") in town_ids and r["station_id"] in parents}
    inherited: dict[str, str] = {}
    for station_id, town_id in own.items():
        parent = parents[station_id]
        if parent in parents and parent not in own:
            inherited.setdefault(parent, town_id)
    return sorted((own | inherited).items())


def with_parent_fallback(records: list[dict], parents: dict[str, str | None]) -> list[dict]:
    own = {record["station_id"]: record for record in records if record["station_id"] in parents}
    inherited: dict[str, dict] = {}
    for station_id, record in own.items():
        parent = parents[station_id]
        if parent in parents and parent not in own:
            inherited.setdefault(parent, record | {"station_id": parent})
    return [*own.values(), *inherited.values()]


def fill_stations(connection: sqlite3.Connection, stations: list[dict], notices: Notices) -> None:
    connection.executemany("UPDATE station SET about_ja = ?, about_en = ? WHERE id = ?", about_rows(stations))
    events = [row for station in stations for row in event_rows(station["station_id"], station["timeline"])]
    insert(connection, "station_event", ("station_id", *EVENT_COLUMNS), events)
    insert(connection, "station_glossary_term", TERM_COLUMNS, [row for s in stations for row in term_rows(s)])
    sources = [row for s in stations for row in source_rows("station", s["station_id"], s, notices)]
    insert(connection, "text_source", SOURCE_COLUMNS, sources)


def fill(connection: sqlite3.Connection, data_dir: Path, parents: dict[str, str | None]) -> None:
    notices = Notices()
    towns = text_records(data_dir, "towns")
    fill_towns(connection, towns, notices)
    records = text_records(data_dir, "stations")
    fill_stations(connection, with_parent_fallback(records, parents), notices)
    links = town_links(records, {town["town_id"] for town in towns}, parents)
    insert(connection, "station_town", ("station_id", "town_id"), links)
    insert(connection, "text_notice", ("id", "body_ja", "body_en"), notices.rows())

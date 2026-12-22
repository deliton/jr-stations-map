import json
import sqlite3
from pathlib import Path

import captions
import romaji
import search_db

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
HIGHLIGHT_COLUMNS = ("town_id", "seq", "title_ja", "title_en", "body_ja", "body_en", "source_id")
STORY_COLUMNS = ("id", "title_ja", "title_en", "intro_ja", "intro_en", "today_ja", "today_en", "source_ids")
STORY_PARTS = ("title", "intro", "today")
GLOSSARY_MAX = 6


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


def drawable(text: str | None) -> bool:
    return text is None or captions.japanese(text) is not None


def highlight_title(item: dict) -> tuple[str | None, str | None]:
    return (item.get("title_ja"), item.get("title_en")) if drawable(item.get("title_ja")) else (None, None)


def highlight_rows(town: dict) -> list[tuple]:
    return [
        (town["town_id"], seq, *highlight_title(item), item["ja"], item.get("en"), item["source"])
        for seq, item in enumerate(town["highlights"])
    ]


def glossary(station: dict) -> list[dict]:
    terms: list[dict] = []
    for term in [*station["glossary"], *((station.get("story") or {}).get("glossary") or [])]:
        new = term["term_ja"] not in {kept["term_ja"] for kept in terms}
        if new and drawable(term["term_ja"]) and drawable(term["ja"]) and len(terms) < GLOSSARY_MAX:
            terms.append(term)
    return terms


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
        for seq, term in enumerate(glossary(station))
    ]


def story_row(station: dict) -> tuple | None:
    story = station.get("story") or {}
    parts = [story.get(key) if story.get(key) and drawable(story[key]["ja"]) else None for key in STORY_PARTS]
    if not any(parts):
        return None
    texts = [value for part in parts for value in ((part["ja"], part.get("en")) if part else (None, None))]
    used = sorted({source for part in parts if part for source in part.get("sources", [])})
    return (station["station_id"], *texts, " ".join(used))


def kana_rows(stations: list[dict]) -> list[tuple]:
    return [
        (
            station["kana"]["kana"],
            romaji.romanize(station["kana"]["kana"]),
            station["station_id"],
            station["kana"]["name_ja"],
        )
        for station in stations
        if station.get("kana")
    ]


def building_rows(stations: list[dict]) -> list[tuple]:
    return [
        (station["story"]["building"]["year"], station["station_id"])
        for station in stations
        if (station.get("story") or {}).get("building")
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
    insert(connection, "town_highlight", HIGHLIGHT_COLUMNS, highlights)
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


def with_story_sources(station: dict) -> dict:
    extra = (station.get("story") or {}).get("extra_sources") or []
    own = {source["id"] for source in station["sources"]}
    return station | {"sources": [*station["sources"], *(source for source in extra if source["id"] not in own)]}


def fill_stations(connection: sqlite3.Connection, stations: list[dict], notices: Notices) -> None:
    connection.executemany("UPDATE station SET about_ja = ?, about_en = ? WHERE id = ?", about_rows(stations))
    events = [row for station in stations for row in event_rows(station["station_id"], station["timeline"])]
    insert(connection, "station_event", ("station_id", *EVENT_COLUMNS), events)
    insert(connection, "station_glossary_term", TERM_COLUMNS, [row for s in stations for row in term_rows(s)])
    insert(connection, "story", STORY_COLUMNS, [row for s in stations if (row := story_row(s))])
    sources = [row for s in stations for row in source_rows("station", s["station_id"], with_story_sources(s), notices)]
    insert(connection, "text_source", SOURCE_COLUMNS, sources)
    fill_names(connection, stations)


def fill_names(connection: sqlite3.Connection, stations: list[dict]) -> None:
    blank = "(name_kana IS NULL OR name_kana = '')"
    rows = kana_rows(stations)
    connection.executemany(
        f"UPDATE station SET name_kana = ?, name_romaji = ? WHERE id = ? AND name_ja = ? AND {blank}", rows
    )
    connection.executemany(
        f"UPDATE station_search SET name_kana = ?1, name_romaji = ?2 WHERE station_id = ?3 AND {blank} "
        "AND EXISTS (SELECT 1 FROM station WHERE id = ?3 AND name_kana = ?1)",
        [(kana, search_db.searchable(romanized), station_id) for kana, romanized, station_id, _ in rows],
    )
    connection.executemany(
        "UPDATE station SET building_year = ? WHERE id = ? AND building_year IS NULL", building_rows(stations)
    )


def place_rows(places: list[dict]) -> list[tuple]:
    return [(history_markdown(place, "ja"), history_markdown(place, "en"), place["place_id"]) for place in places]


def history_markdown(place: dict, key: str) -> str | None:
    texts = [item.get(key) for item in place["history"]]
    shown = all(drawable(item["ja"]) for item in place["history"])
    return "\n\n".join(texts) if texts and all(texts) and shown else None


def fill_places(connection: sqlite3.Connection, data_dir: Path, notices: Notices) -> None:
    ids: dict[str, list[str]] = {}
    for place_id, qid in connection.execute("SELECT id, qid FROM place WHERE qid IS NOT NULL"):
        ids.setdefault(qid, []).append(place_id)
    records = [record for record in text_records(data_dir, "places") if record["history"]]
    places = [record | {"place_id": place_id} for record in records for place_id in ids.get(record["place_id"], [])]
    connection.executemany("UPDATE place SET history_ja_md = ?, history_en_md = ? WHERE id = ?", place_rows(places))
    sources = [row for place in places for row in source_rows("place", place["place_id"], place, notices)]
    insert(connection, "text_source", SOURCE_COLUMNS, sources)


def fill(connection: sqlite3.Connection, data_dir: Path, parents: dict[str, str | None]) -> None:
    notices = Notices()
    towns = text_records(data_dir, "towns")
    fill_towns(connection, towns, notices)
    records = text_records(data_dir, "stations")
    fill_stations(connection, with_parent_fallback(records, parents), notices)
    links = town_links(records, {town["town_id"] for town in towns}, parents)
    insert(connection, "station_town", ("station_id", "town_id"), links)
    fill_places(connection, data_dir, notices)
    insert(connection, "text_notice", ("id", "body_ja", "body_en"), notices.rows())

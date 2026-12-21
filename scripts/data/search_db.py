import sqlite3

import romaji

TABLES = ("station_search", "line_search", "place_search")
STATION_COLUMNS = ("station_id", "name_ja", "name_kana", "name_en", "name_romaji")
LINE_COLUMNS = ("line_id", "name_ja", "name_kana", "name_romaji", "name_en")
PLACE_COLUMNS = ("place_id", "name_ja", "name_formal", "name_kana", "name_romaji", "name_en")
JOINERS = str.maketrans("", "", "-\u2010\u2011'’")


def searchable(text: str | None) -> str | None:
    if not text:
        return None
    joined = text.translate(JOINERS)
    return text if joined == text else f"{text} {joined}"


def station_rows(stations: list[dict]) -> list[tuple]:
    return [
        (s["id"], s["name_ja"], s["name_kana"], searchable(s["name_en"]), searchable(s["name_romaji"]))
        for s in stations
    ]


def line_rows(lines: list[dict], items: list[dict]) -> list[tuple]:
    kana = {item["id"]: item.get("name_kana") for item in items}
    rows = []
    for line in lines:
        reading = kana.get(line["qid"])
        romanized = searchable(romaji.romanize(reading))
        rows.append((line["id"], line["name_ja"], reading, romanized, searchable(line["name_en"])))
    return rows


def place_rows(places: list[dict]) -> list[tuple]:
    rows = []
    for place in places:
        reading = place.get("name_kana")
        romanized = searchable(romaji.romanize(reading))
        rows.append(
            (place["id"], place["name_ja"], place["name_formal_ja"], reading, romanized, searchable(place["name_en"]))
        )
    return rows


def fill(connection: sqlite3.Connection, data: dict, insert) -> None:
    insert(connection, "station_search", STATION_COLUMNS, station_rows(data["stations"]))
    insert(connection, "line_search", LINE_COLUMNS, line_rows(data["lines"], data["line_items"]))
    insert(connection, "place_search", PLACE_COLUMNS, place_rows(data["places"]))


def snapshot(connection: sqlite3.Connection) -> dict[str, list]:
    return {table: connection.execute(f"SELECT * FROM {table} ORDER BY 1").fetchall() for table in TABLES}

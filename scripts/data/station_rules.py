import json
from pathlib import Path

RULES = Path(__file__).with_name("station_rules.json")


def load(path: Path = RULES) -> dict:
    return json.loads(path.read_text(encoding="utf-8"))


def with_numbers(codes: list[dict], numbers: list[dict], known: set[str]) -> list[dict]:
    have = {(row["station"], row["code"].replace(" ", "")) for row in codes}
    extra = [
        {"station": entry["station"], "code": entry["number"], "line": None, "operator": None, "kind": None}
        for entry in numbers
        if entry["station"] in known and (entry["station"], entry["number"]) not in have
    ]
    return sorted(codes + extra, key=lambda row: (row["station"], row["code"], row["line"] or ""))


def without_numbers(codes: list[dict], wrong: list[dict]) -> list[dict]:
    drop = {(entry["station"], entry["number"]) for entry in wrong}
    return [row for row in codes if (row["station"], row["code"].replace(" ", "")) not in drop]


def with_closures(stations: list[dict], closed: list[dict]) -> list[dict]:
    return with_status(stations, closed, "closed")


def with_interchanges(interchanges: list[dict], extra: list[dict], known: set[str]) -> list[dict]:
    have = {(row["station"], row["name_ja"]) for row in interchanges}
    added = [
        {"station": entry["station"], "other": None, "name_ja": entry["name_ja"]}
        for entry in extra
        if entry["station"] in known and (entry["station"], entry["name_ja"]) not in have
    ]
    return sorted(interchanges + added, key=lambda row: (row["station"], row["other"] or "", row["name_ja"]))


def with_status(stations: list[dict], entries: list[dict], status: str) -> list[dict]:
    ids = {entry["station"] for entry in entries}
    return [{**s, "status": status} if s["id"] in ids and s["status"] == "open" else s for s in stations]


def with_buses(stations: list[dict], entries: list[dict]) -> list[dict]:
    ids = {entry["station"] for entry in entries}
    return [{**s, "service": "brt"} if s["id"] in ids else s for s in stations]


def with_fields(stations: list[dict], corrections: list[dict]) -> list[dict]:
    fixes: dict[str, dict] = {}
    for entry in corrections:
        fixes.setdefault(entry["station"], {}).update(entry["set"])
    return [{**s, **fixes.get(s["id"], {})} for s in stations]


def corrected(stations: list[dict], rules: dict) -> list[dict]:
    stations = with_fields(stations, rules["corrections"])
    stations = with_status(stations, rules["suspended"], "suspended")
    return with_closures(stations, rules["closed"])

import json
from pathlib import Path

TABLES = (
    "operators",
    "stations",
    "photos",
    "adjacency",
    "codes",
    "station_lines",
    "line_items",
    "lines",
    "line_shapes",
    "line_tracks",
    "station_pins",
    "popular_missing",
    "admin",
    "other_lines",
    "interchanges",
    "places",
    "place_photos",
    "station_places",
)
STATION_LICENSE = "CC0-1.0"
ATTRIBUTION = (
    "Station data: Wikidata contributors, CC0 1.0. "
    "Places: Wikidata contributors, CC0 1.0. "
    "Food and viewpoints marked OpenStreetMap: © OpenStreetMap contributors, ODbL 1.0, "
    "https://www.openstreetmap.org/copyright. "
    "Photos: Wikimedia Commons, author and license shown with each photo. "
    "Line shapes: 「国土数値情報（鉄道データ）」（国土交通省）, CC BY 4.0, processed. "
    "Prefectures and cities: 「国土数値情報（行政区域データ）」（国土交通省）, CC BY 4.0, processed."
)


def read(data_dir: Path, name: str, default):
    path = data_dir / f"{name}.json"
    if not path.exists():
        return default
    return json.loads(path.read_text(encoding="utf-8"))


def write(data_dir: Path, name: str, content) -> None:
    data_dir.mkdir(parents=True, exist_ok=True)
    text = json.dumps(content, ensure_ascii=False, indent=1, sort_keys=True)
    (data_dir / f"{name}.json").write_text(text + "\n", encoding="utf-8")


def load(data_dir: Path) -> dict:
    loaded = {name: read(data_dir, name, []) for name in TABLES}
    loaded["meta"] = read(data_dir, "meta", {})
    loaded["coverage"] = read(data_dir, "coverage", {})
    return loaded

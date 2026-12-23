import io
import json
import math
import urllib.error
import zipfile
from collections import defaultdict
from collections.abc import Callable, Iterator
from concurrent.futures import ThreadPoolExecutor

from geo import distance_km
from mlit import Downloader, download
from wikidata import run_query, value

URL = "https://nlftp.mlit.go.jp/ksj/gml/data/N03/N03-{year}/N03-{year}0101_{code:02d}_GML.zip"
PREFECTURES = range(1, 48)
CELL = 0.05
UNASSIGNED = "所属未定地"
NEAR_KM = 1.0
DANTAI = "P429"
PARALLEL = 8

Point = tuple[float, float]
Locate = Callable[[dict[str, Point]], list[dict]]


def edition(first_year: int, get: Downloader = download) -> tuple[int, bytes]:
    for year in range(first_year, first_year - 4, -1):
        try:
            return year, get(URL.format(year=year, code=PREFECTURES[0]))
        except urllib.error.HTTPError as error:
            if error.code != 404:
                raise
    raise RuntimeError(f"no N03 edition found from {first_year} back four years")


def archives(year: int, first: bytes, get: Downloader = download) -> Iterator[bytes]:
    yield first
    urls = [URL.format(year=year, code=code) for code in PREFECTURES[1:]]
    with ThreadPoolExecutor(max_workers=PARALLEL) as pool:
        yield from pool.map(get, urls)


def features(content: bytes) -> list[dict]:
    with zipfile.ZipFile(io.BytesIO(content)) as archive:
        names = sorted(name for name in archive.namelist() if name.lower().endswith(".geojson"))
        if not names:
            raise ValueError(f"no *.geojson in the N03 archive: {archive.namelist()}")
        return json.loads(archive.read(names[0]))["features"]


def area(properties: dict) -> dict | None:
    municipality = properties.get("N03_004")
    if not municipality or municipality == UNASSIGNED or not properties.get("N03_007"):
        return None
    return {
        "code": properties["N03_007"],
        "prefecture_ja": properties["N03_001"],
        "municipality_ja": municipality,
        "ward_ja": properties.get("N03_005"),
    }


def polygons(geometry: dict) -> list[list[list[list[float]]]]:
    if geometry["type"] == "Polygon":
        return [geometry["coordinates"]]
    if geometry["type"] == "MultiPolygon":
        return geometry["coordinates"]
    return []


def in_ring(point: Point, ring: list[list[float]]) -> bool:
    lat, lon = point
    inside = False
    for (x1, y1, *_), (x2, y2, *_) in zip(ring, ring[1:] + ring[:1], strict=True):
        if (y1 > lat) != (y2 > lat) and lon < x1 + (lat - y1) * (x2 - x1) / (y2 - y1):
            inside = not inside
    return inside


def in_polygon(point: Point, rings: list[list[list[float]]]) -> bool:
    return in_ring(point, rings[0]) and not any(in_ring(point, hole) for hole in rings[1:])


def cell(lat: float, lon: float) -> tuple[int, int]:
    return math.floor(lat / CELL), math.floor(lon / CELL)


def grid(points: dict[str, Point]) -> dict[tuple[int, int], list[str]]:
    cells: dict[tuple[int, int], list[str]] = defaultdict(list)
    for station, (lat, lon) in sorted(points.items()):
        cells[cell(lat, lon)].append(station)
    return cells


def bounds(ring: list[list[float]], margin: float = 0.0) -> tuple[float, float, float, float]:
    lons = [p[0] for p in ring]
    lats = [p[1] for p in ring]
    return min(lats) - margin, min(lons) - margin, max(lats) + margin, max(lons) + margin


def candidates(cells: dict[tuple[int, int], list[str]], box: tuple[float, float, float, float]) -> list[str]:
    low, high = cell(box[0], box[1]), cell(box[2], box[3])
    found = []
    for i in range(low[0], high[0] + 1):
        for j in range(low[1], high[1] + 1):
            found += cells.get((i, j), [])
    return found


def edge_km(point: Point, rings: list[list[list[float]]]) -> float:
    return min(distance_km(point, (p[1], p[0])) for ring in rings for p in ring)


def margin_degrees() -> float:
    return NEAR_KM / 90.0


class Matches:
    def __init__(self) -> None:
        self.found: dict[str, dict] = {}
        self.near: dict[str, tuple[float, dict]] = {}

    def record(self, station: str, point: Point, row: dict, rings: list[list[list[float]]]) -> None:
        if in_polygon(point, rings):
            self.found[station] = row
            return
        gap = edge_km(point, rings)
        if gap <= NEAR_KM and gap < self.near.get(station, (math.inf,))[0]:
            self.near[station] = (gap, row)

    def rows(self) -> list[dict]:
        result = dict(self.found)
        for station, (_, row) in self.near.items():
            result.setdefault(station, row)
        return [{"station": station, **result[station]} for station in sorted(result)]


def shapes(content: bytes) -> Iterator[tuple[dict, list[list[list[float]]]]]:
    for feature in features(content):
        row = area(feature["properties"])
        if row:
            for rings in polygons(feature["geometry"]):
                yield row, rings


def scan(content: bytes, points: dict[str, Point], matches: Matches) -> None:
    cells = grid({sid: p for sid, p in points.items() if sid not in matches.found})
    for row, rings in shapes(content):
        for station in candidates(cells, bounds(rings[0], margin_degrees())):
            if station not in matches.found:
                matches.record(station, points[station], row, rings)


def locate(points: dict[str, Point], contents: Iterator[bytes]) -> list[dict]:
    matches = Matches()
    for content in contents:
        scan(content, points, matches)
    return matches.rows()


class Areas:
    def __init__(self, first_year: int, get: Downloader = download) -> None:
        self.year, self.first = edition(first_year, get)
        self.get = get
        self.contents: list[bytes] = []

    @property
    def name(self) -> str:
        return f"N03-{self.year}"

    def archives(self) -> Iterator[bytes]:
        if self.contents:
            yield from self.contents
            return
        read = []
        for content in archives(self.year, self.first, self.get):
            read.append(content)
            yield content
        self.contents = read

    def locate(self, points: dict[str, Point]) -> list[dict]:
        return locate(points, self.archives())


def names_query() -> str:
    return f"""SELECT ?code ?ja ?en WHERE {{
  ?item wdt:{DANTAI} ?code .
  FILTER NOT EXISTS {{ ?item wdt:P576 ?ended }}
  OPTIONAL {{ ?item rdfs:label ?ja . FILTER(LANG(?ja) = "ja") }}
  OPTIONAL {{ ?item rdfs:label ?en . FILTER(LANG(?en) = "en") }}
}}"""


def parse_names(bindings: list[dict]) -> dict[str, list[dict]]:
    names: dict[str, list[dict]] = defaultdict(list)
    for binding in bindings:
        code = value(binding, "code") or ""
        if len(code) == 6 and code.isdigit():
            names[code[:5]].append({"ja": value(binding, "ja"), "en": value(binding, "en")})
    return {code: sorted(rows, key=lambda row: (row["ja"] or "", row["en"] or "")) for code, rows in names.items()}


def fetch_names(request) -> dict[str, list[dict]]:
    return parse_names(run_query(names_query(), request))


def english(names: dict[str, list[dict]], code: str, ja: str | None) -> str | None:
    rows = names.get(code, [])
    same = [row for row in rows if row["ja"] == ja]
    chosen = (same or rows or [{"en": None}])[0]
    return chosen["en"]


def place(row: dict, names: dict[str, list[dict]]) -> dict:
    prefecture_code = row["code"][:2] + "000"
    municipality_code = row["code"] if not row["ward_ja"] else None
    city_en = english(names, municipality_code, row["municipality_ja"]) if municipality_code else None
    city_ja = row["municipality_ja"]
    if row["ward_ja"]:
        city_ja = row["municipality_ja"] + row["ward_ja"]
        ward_en = english(names, row["code"], row["ward_ja"])
        parent_en = parent_city_en(names, row)
        city_en = ", ".join(part for part in (ward_en, parent_en) if part) or None
    return {
        "prefecture_ja": row["prefecture_ja"],
        "prefecture_en": english(names, prefecture_code, row["prefecture_ja"]),
        "city_ja": city_ja,
        "city_en": city_en,
    }


def parent_city_en(names: dict[str, list[dict]], row: dict) -> str | None:
    matches = sorted(
        code
        for code, rows in names.items()
        if code[:2] == row["code"][:2] and any(r["ja"] == row["municipality_ja"] for r in rows)
    )
    return english(names, matches[0], row["municipality_ja"]) if matches else None


def by_station(rows: list[dict], names: dict[str, list[dict]]) -> dict[str, dict]:
    return {row["station"]: place(row, names) for row in rows}

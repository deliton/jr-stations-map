import io
import json
import urllib.error
import urllib.request
import zipfile
from collections.abc import Callable

from web import USER_AGENT

URL = "https://nlftp.mlit.go.jp/ksj/gml/data/N02/N02-{yy}/N02-{yy}_GML.zip"
JR_COMPANIES = {
    "北海道旅客鉄道": "jr-hokkaido",
    "東日本旅客鉄道": "jr-east",
    "東海旅客鉄道": "jr-central",
    "西日本旅客鉄道": "jr-west",
    "四国旅客鉄道": "jr-shikoku",
    "九州旅客鉄道": "jr-kyushu",
}
SHINKANSEN_OPERATOR_TYPE = "1"

Downloader = Callable[[str], bytes]


def download(url: str) -> bytes:
    request = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    with urllib.request.urlopen(request, timeout=300) as response:
        return response.read()


def latest(first_year: int, get: Downloader = download) -> tuple[str, bytes]:
    for year in range(first_year, first_year - 4, -1):
        edition = f"N02-{year % 100:02d}"
        try:
            return edition, get(URL.format(yy=f"{year % 100:02d}"))
        except urllib.error.HTTPError as error:
            if error.code != 404:
                raise
    raise RuntimeError(f"no N02 edition found from {first_year} back four years")


def member(archive: zipfile.ZipFile, suffix: str) -> str:
    names = [name for name in archive.namelist() if name.lower().endswith(suffix.lower())]
    utf8 = [name for name in names if "utf-8" in name.lower() or "utf8" in name.lower()]
    found = utf8 or names
    if not found:
        raise ValueError(f"no *{suffix} in the N02 archive: {archive.namelist()}")
    return sorted(found)[0]


def lines_of(geometry: dict) -> list[list[list[float]]]:
    if geometry["type"] == "LineString":
        return [geometry["coordinates"]]
    if geometry["type"] == "MultiLineString":
        return geometry["coordinates"]
    return []


def features(archive: zipfile.ZipFile, suffix: str) -> list[dict]:
    return json.loads(archive.read(member(archive, suffix)))["features"]


def jr_sections(content: bytes) -> list[dict]:
    with zipfile.ZipFile(io.BytesIO(content)) as archive:
        found = features(archive, "RailroadSection.geojson")
    sections = []
    for feature in found:
        properties = feature["properties"]
        operator = JR_COMPANIES.get(properties.get("N02_004", ""))
        if not operator:
            continue
        for coordinates in lines_of(feature["geometry"]):
            sections.append(
                {
                    "operator": operator,
                    "shinkansen": str(properties.get("N02_002")) == SHINKANSEN_OPERATOR_TYPE,
                    "name": properties.get("N02_003", ""),
                    "points": [(round(lon, 6), round(lat, 6)) for lon, lat, *_ in coordinates],
                }
            )
    return sections


def station_features(content: bytes) -> list[dict]:
    with zipfile.ZipFile(io.BytesIO(content)) as archive:
        found = features(archive, "Station.geojson")
    stations = []
    for feature in found:
        properties = feature["properties"]
        points = [point for path in lines_of(feature["geometry"]) for point in path]
        if not points or not properties.get("N02_005"):
            continue
        lon = sum(p[0] for p in points) / len(points)
        lat = sum(p[1] for p in points) / len(points)
        stations.append(
            {
                "operator": properties.get("N02_004", ""),
                "shinkansen": str(properties.get("N02_002")) == SHINKANSEN_OPERATOR_TYPE,
                "line": properties.get("N02_003", ""),
                "name": properties["N02_005"],
                "point": (round(lat, 6), round(lon, 6)),
                "track": [(round(p[0], 6), round(p[1], 6)) for p in points],
            }
        )
    return stations


def other_stations(content: bytes) -> list[dict]:
    return [
        {key: station[key] for key in ("operator", "line", "name", "point")}
        for station in station_features(content)
        if station["operator"] not in JR_COMPANIES
    ]


def jr_stations(content: bytes) -> list[dict]:
    return [
        {**station, "operator": JR_COMPANIES[station["operator"]]}
        for station in station_features(content)
        if station["operator"] in JR_COMPANIES
    ]

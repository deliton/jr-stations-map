import concurrent.futures
import re
from dataclasses import dataclass

import commons
from web import request_json

WORKERS = 4
SPARES = 2
MIN_WIDTH = 1200
MIN_ASPECT = 0.75
MAX_ASPECT = 2.0
RASTER = {"image/jpeg", "image/png", "image/webp"}
DRAWINGS = r"路線図|構内図|案内図|地図|配線図|図面|[Mm]ap\b|[Pp]lan\b|[Ll]ogo|[Dd]iagram"
VEHICLES = r"\d\s*(系|形|[Ss]eries)|\b[EDM]C\d|\bEMU\b|\bDMU\b"


@dataclass(frozen=True)
class Kind:
    count: int
    skip: re.Pattern


STATION = Kind(4, re.compile(f"{DRAWINGS}|{VEHICLES}"))
PLACE = Kind(5, re.compile(DRAWINGS))


def usable(candidate: dict, kind: Kind) -> bool:
    width, height = candidate["width"], candidate["height"]
    if candidate["mime"] not in RASTER or width < MIN_WIDTH or not height:
        return False
    if not MIN_ASPECT <= width / height <= MAX_ASPECT:
        return False
    return not kind.skip.search(candidate["file"])


def ordered(first: str | None, candidates: list[dict]) -> list[str]:
    seen: set[str] = set()
    fresh: list[str] = []
    repeated: list[str] = []
    for item in candidates:
        if item["file"] == first:
            continue
        (repeated if item["user"] in seen else fresh).append(item["file"])
        seen.add(item["user"])
    return ([first] if first else []) + fresh + repeated


def shortlist(owner: dict, files: list[dict], kind: Kind) -> list[str]:
    good = [item for item in files if usable(item, kind)]
    return ordered(owner.get("photo"), good)[: kind.count + SPARES]


def listed(categories: list[str], request, workers: int) -> dict[str, list[dict]]:
    unique = sorted(set(categories))
    with concurrent.futures.ThreadPoolExecutor(workers) as pool:
        return dict(zip(unique, pool.map(lambda name: commons.category_files(name, request), unique), strict=True))


def rows(owner_id: str, files: list[str], found: dict[str, dict], count: int) -> list[dict]:
    kept = [found[name] for name in files if name in found][:count]
    return [{**photo, "owner_id": owner_id, "position": index} for index, photo in enumerate(kept)]


def collect(owners: list[dict], kind: Kind, request=request_json, workers: int = WORKERS) -> list[dict]:
    files = listed([owner["commons_category"] for owner in owners if owner.get("commons_category")], request, workers)
    picks = {
        owner["id"]: shortlist(owner, files.get(owner.get("commons_category") or "", []), kind) for owner in owners
    }
    found = commons.fetch_photos([name for names in picks.values() for name in names], request, workers)
    return [row for owner in owners for row in rows(owner["id"], picks[owner["id"]], found, kind.count)]

import concurrent.futures
import re
import sys
from dataclasses import dataclass

import commons

WORKERS = 3
SPARES = 2
SUBCATEGORIES = 3
MIN_WIDTH = 1200
MIN_ASPECT = 0.75
MAX_ASPECT = 2.0
RASTER = {"image/jpeg", "image/png", "image/webp"}
DRAWINGS = r"路線図|構内図|案内図|地図|配線図|図面|[Mm]ap\b|[Pp]lan\b|[Ll]ogo|[Dd]iagram"
NOTICES = (
    r"発車標|案内|時刻表|運賃表|乗車券|切符|入場券|駅名標|トイレ|[Tt]icket|[Tt]oilet|[Tt]imetable|"
    r"[Ss]ign(board)?s?\b|[Nn]ame[ _-]?board|[Dd]eparture board"
)
OFF_TOPIC_SUBCATEGORY = re.compile(r"[Hh]istory|[Tt]rains?\b|[Rr]olling stock|[Ff]ormer|\b1\d{3}s?\b|[Mm]aps?\b")
OTHER_COMPANIES = (
    r"阪神|阪急|近鉄|南海|京阪|京急|京王|小田急|東急|西武|東武|名鉄|メトロ|地下鉄|市営|都営|"
    r"Hanshin|Hankyu|Kintetsu|Nankai|Keihan|Keikyu|Keio|Odakyu|Tokyu|Seibu|Tobu|Meitetsu|Metro\b|Subway"
)
MACHINES = r"精算機|券売機|自動改札機|[Mm]achine"
MINIATURES = r"[Ll][Ee][Gg][Oo][Ll][Aa][Nn][Dd]|[Mm]iniland|[Tt]obu World Square|レゴランド|ワールドスクウェア"
VEHICLES = r"\d\s*(系|形|[Ss]eries)|\b[EDM]C\d|\bEMU\b|\bDMU\b"


@dataclass(frozen=True)
class Kind:
    count: int
    skip: re.Pattern
    budget: int


STATION = Kind(4, re.compile(f"{DRAWINGS}|{NOTICES}|{VEHICLES}|{OTHER_COMPANIES}|{MACHINES}"), 2000)
PLACE = Kind(5, re.compile(f"{DRAWINGS}|{NOTICES}|{MINIATURES}"), 2000)
THEME_PARK = Kind(5, re.compile(f"{DRAWINGS}|{NOTICES}"), 2000)


def is_theme_park(owner: dict) -> bool:
    return any(re.search(MINIATURES, owner.get(name) or "") for name in ("name_ja", "name_en"))


def usable(candidate: dict, kind: Kind) -> bool:
    width, height = candidate["width"], candidate["height"]
    if candidate["mime"] not in RASTER or width < MIN_WIDTH or not height:
        return False
    if not MIN_ASPECT <= width / height <= MAX_ASPECT:
        return False
    return not kind.skip.search(candidate["file"])


def leading(owner: dict) -> list[str]:
    first = [owner["photo"]] if owner.get("photo") else []
    return list(dict.fromkeys(first + owner.get("added_photos", [])))


def allowed(owner: dict, names: list[str]) -> list[str]:
    return [name for name in names if name not in owner.get("dropped_photos", ())]


def ordered(first: list[str], candidates: list[dict]) -> list[str]:
    seen: set[str] = set()
    fresh: list[str] = []
    repeated: list[str] = []
    for item in candidates:
        if item["file"] in first:
            continue
        (repeated if item["user"] in seen else fresh).append(item["file"])
        seen.add(item["user"])
    return first + fresh + repeated


def shortlist(owner: dict, files: list[dict], kind: Kind) -> list[str]:
    own = THEME_PARK if kind is PLACE and is_theme_park(owner) else kind
    good = [item for item in files if usable(item, own)]
    unique = list({item["file"]: item for item in reversed(good)}.values())[::-1]
    return allowed(owner, ordered(leading(owner), unique))[: kind.count + SPARES]


def listed(categories: list[str], request, workers: int) -> dict[str, dict]:
    unique = sorted(set(categories))
    with concurrent.futures.ThreadPoolExecutor(workers) as pool:
        answers = pool.map(lambda name: commons.category_members(name, request), unique)
        return dict(zip(unique, answers, strict=True))


def subcategories(category: str, found: dict) -> list[str]:
    near = [name for name in found["subcats"] if category.casefold() in name.casefold()]
    return [name for name in near if not OFF_TOPIC_SUBCATEGORY.search(name)][:SUBCATEGORIES]


def short(category: str, found: dict, kind: Kind) -> bool:
    return sum(usable(item, kind) for item in found["files"]) < kind.count


def capped(wanted: dict[str, list[str]], limit: int) -> dict[str, list[str]]:
    result: dict[str, list[str]] = {}
    for name, subs in wanted.items():
        if len(subs) > limit:
            break
        result[name] = subs
        limit -= len(subs)
    return result


def with_subcategories(listing: dict[str, dict], kind: Kind, request, workers: int) -> dict[str, list[dict]]:
    wanted = {name: subcategories(name, found) for name, found in listing.items() if short(name, found, kind)}
    wanted = capped(wanted, max(kind.budget - len(listing), 0))
    deeper = listed([sub for subs in wanted.values() for sub in subs], request, workers)
    files = {name: list(found["files"]) for name, found in listing.items()}
    for name, subs in wanted.items():
        files[name] += [item for sub in subs for item in deeper[sub]["files"]]
    return files


def rows(owner_id: str, files: list[str], found: dict[str, dict], count: int) -> list[dict]:
    kept = [found[name] for name in files if name in found][:count]
    return [{**photo, "owner_id": owner_id, "position": index} for index, photo in enumerate(kept)]


def previous_files(previous: list[dict]) -> dict[str, list[str]]:
    found: dict[str, list[tuple[int, str]]] = {}
    for row in previous:
        found.setdefault(row["owner_id"], []).append((row["position"], row["file"]))
    return {owner: [name for _, name in sorted(rows)] for owner, rows in found.items()}


def settled(owner: dict, files: list[str], kind: Kind) -> bool:
    first = leading(owner)[: kind.count]
    return len(files) >= kind.count and files[: len(first)] == first


def to_list(fresh: list[dict], before: dict[str, list[str]], limit: int) -> list[str]:
    chosen: list[str] = []
    for owner in sorted(fresh, key=lambda item: (len(before.get(item["id"], [])), item["id"])):
        category = owner.get("commons_category")
        if category and category not in chosen and len(chosen) < limit:
            chosen.append(category)
    return chosen


def waiting(owner: dict, before: dict[str, list[str]]) -> list[str]:
    names = before.get(owner["id"], [])
    first = leading(owner) if owner.get("added_photos") or not names else []
    return list(dict.fromkeys(first + names))


def pick(owner: dict, files: dict[str, list[dict]], before: dict[str, list[str]], kind: Kind) -> list[str]:
    category = owner.get("commons_category") or ""
    if category and category not in files:
        return waiting(owner, before)
    return shortlist(owner, files.get(category, []), kind)


def collect(
    owners: list[dict], kind: Kind, request=None, previous: list[dict] = (), workers: int = WORKERS
) -> list[dict]:
    request = request or commons.throttled
    before = previous_files(list(previous))
    before |= {owner["id"]: allowed(owner, before[owner["id"]]) for owner in owners if owner["id"] in before}
    kept = {owner["id"]: before[owner["id"]] for owner in owners if settled(owner, before.get(owner["id"], []), kind)}
    fresh = [owner for owner in owners if owner["id"] not in kept]
    listing = listed(to_list(fresh, before, kind.budget - kind.budget // 5), request, workers)
    print(f"photos: {len(kept)} galleries kept, {len(listing)} categories listed", file=sys.stderr, flush=True)
    files = with_subcategories(listing, kind, request, workers)
    picks = {owner["id"]: pick(owner, files, before, kind) for owner in fresh}
    picks |= kept
    found = commons.fetch_photos([name for names in picks.values() for name in names], request, workers)
    print(f"photos: credits for {len(found)} files", file=sys.stderr, flush=True)
    return [row for owner in owners for row in rows(owner["id"], picks[owner["id"]], found, kind.count)]

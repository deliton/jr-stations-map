from collections import defaultdict

from geo import distance_km

MAX_KM = 0.5
SUFFIX = "駅"
COMPANY_PREFIXES = ("JR北海道", "JR東日本", "JR東海", "JR西日本", "JR四国", "JR九州")


def base_name(name: str | None) -> str:
    text = (name or "").removesuffix(SUFFIX)
    for prefix in COMPANY_PREFIXES:
        text = text.removeprefix(prefix)
    return text


EN_PREFIXES = ("JR Hokkaido ", "JR East ", "JR Central ", "JR West ", "JR Shikoku ", "JR Kyushu ")


def base_name_en(name: str | None) -> str:
    text = (name or "").removesuffix(" Station")
    for prefix in EN_PREFIXES:
        text = text.removeprefix(prefix)
    return text


def other_lines(stations: list[dict], others: list[dict]) -> list[dict]:
    by_name: dict[str, list[dict]] = defaultdict(list)
    for other in others:
        by_name[base_name(other["name"])].append(other)
    rows = {}
    for station in stations:
        if station["lat"] is None or station["parent_id"]:
            continue
        here = (station["lat"], station["lon"])
        for other in by_name.get(base_name(station["name_ja"]), []):
            if distance_km(here, other["point"]) <= MAX_KM:
                key = (station["id"], other["operator"], other["line"])
                rows[key] = {"station": station["id"], "operator_ja": other["operator"], "line_ja": other["line"]}
    return [rows[key] for key in sorted(rows)]

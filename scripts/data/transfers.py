import re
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


QUALIFIER = re.compile(r"\s*[(（][^()（）]*[)）]$")
SPELLINGS = str.maketrans({"ヶ": "ケ", "ヵ": "カ", "驒": "騨", "祗": "祇"})
BARE_PREFIX = "JR"


def match_name(name: str | None) -> str:
    text = base_name(QUALIFIER.sub("", name or "").translate(SPELLINGS))
    return text.removeprefix(BARE_PREFIX) or text


def spellings(name: str | None) -> set[str]:
    text = base_name(name)
    return {text, text.replace("ヶ", "ケ"), text.replace("ケ", "ヶ")} - {""}


STOP_IN_FRONT = re.compile(r"駅(前|東口|西口|南口|北口)$")
OTHER_PREFIXES = re.compile(r"^(京阪|京成|西鉄|山陽|津軽|近鉄|阪急|阪神|名鉄|南海|東武|西武|京急|相鉄)(?=.)")


def other_names(name: str) -> set[str]:
    text = STOP_IN_FRONT.sub("", name)
    return {match_name(found) for found in (name, text, OTHER_PREFIXES.sub("", text))}


EN_PREFIXES = ("JR Hokkaido ", "JR East ", "JR Central ", "JR West ", "JR Shikoku ", "JR Kyushu ")


def base_name_en(name: str | None) -> str:
    text = (name or "").removesuffix(" Station")
    for prefix in EN_PREFIXES:
        text = text.removeprefix(prefix)
    return text


def interchange_names(interchanges: list[dict]) -> dict[str, set[str]]:
    names: dict[str, set[str]] = defaultdict(set)
    for row in interchanges:
        name = match_name(row["name_ja"])
        names[row["station"]] |= {name[index:] for index in range(len(name) - 1)}
    return names


def other_lines(stations: list[dict], others: list[dict], interchanges: list[dict] = ()) -> list[dict]:
    by_name: dict[str, list[dict]] = defaultdict(list)
    for other in others:
        for name in sorted(other_names(other["name"])):
            by_name[name].append(other)
    linked = interchange_names(list(interchanges))
    rows = {}
    for station in stations:
        if station["lat"] is None or station["parent_id"]:
            continue
        here = (station["lat"], station["lon"])
        for name in sorted({match_name(station["name_ja"])} | linked.get(station["id"], set())):
            for other in by_name.get(name, []):
                if distance_km(here, other["point"]) <= MAX_KM:
                    key = (station["id"], other["operator"], other["line"])
                    rows[key] = {"station": station["id"], "operator_ja": other["operator"], "line_ja": other["line"]}
    return [rows[key] for key in sorted(rows)]

import time
import urllib.parse

from web import Throttle, request_json

API = "https://ja.wikipedia.org/w/api.php"
TITLES = 20
SECONDS_APART = 1.0
throttled = Throttle(request_json, SECONDS_APART, sleep=time.sleep)


class WikipediaError(RuntimeError):
    pass


def url(titles: list[str], more: dict[str, str]) -> str:
    options = {
        "action": "query",
        "format": "json",
        "formatversion": "2",
        "prop": "categories|extracts",
        "exintro": "1",
        "explaintext": "1",
        "exlimit": str(TITLES),
        "cllimit": "500",
        "titles": "|".join(titles),
    }
    return f"{API}?{urllib.parse.urlencode(options | more)}"


def merge(found: dict[str, dict], pages: list[dict]) -> None:
    for page in pages:
        if page.get("missing"):
            continue
        entry = found.setdefault(page["title"], {"categories": [], "intro": ""})
        entry["categories"] += [item["title"].split(":", 1)[1] for item in page.get("categories", [])]
        entry["intro"] = entry["intro"] or page.get("extract", "")


def batch(titles: list[str], request) -> dict[str, dict]:
    found: dict[str, dict] = {}
    more: dict[str, str] = {}
    while True:
        payload = request(url(titles, more), None)
        if "query" not in payload:
            raise WikipediaError(f"Wikipedia did not answer for {titles[0]}: {payload.get('error')}")
        merge(found, payload["query"]["pages"])
        if "continue" not in payload:
            return found
        more = {key: str(value) for key, value in payload["continue"].items()}


def articles(titles: set[str], request=None) -> dict[str, dict]:
    ordered = sorted(titles)
    found: dict[str, dict] = {}
    for start in range(0, len(ordered), TITLES):
        found |= batch(ordered[start : start + TITLES], request or throttled)
    return found

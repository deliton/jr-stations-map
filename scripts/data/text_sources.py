import urllib.parse

import text_names
import text_sections
from web import request_json

WIKIDATA_API = "https://www.wikidata.org/w/api.php"
JAWIKI_API = "https://ja.wikipedia.org/w/api.php"
JAWIKI_ARTICLE = "https://ja.wikipedia.org/wiki/"
LOCATED_IN = "P131"
END_TIME = "P582"
STATION_LIMIT = 12000
AREA_LIMIT = 6000
WARD = "区"
WIKIPEDIA_LICENSE = "CC BY-SA 4.0"
WIKIPEDIA_LICENSE_URL = "https://creativecommons.org/licenses/by-sa/4.0/deed.ja"


def api_url(base: str, params: dict[str, str]) -> str:
    return base + "?" + urllib.parse.urlencode({**params, "format": "json", "formatversion": "2"})


def entity(qid: str, request=request_json) -> dict:
    url = api_url(
        WIKIDATA_API,
        {
            "action": "wbgetentities",
            "ids": qid,
            "props": "sitelinks|claims|labels",
            "sitefilter": "jawiki",
            "languages": "ja|en",
        },
    )
    return request(url)["entities"].get(qid, {})


def label_pair(item: dict) -> dict[str, str]:
    labels = item.get("labels") or {}
    ja = (labels.get("ja") or {}).get("value")
    en = (labels.get("en") or {}).get("value")
    return {ja: en} if ja and en else {}


def jawiki_title(item: dict) -> str | None:
    return ((item.get("sitelinks") or {}).get("jawiki") or {}).get("title")


def current_claim(claim: dict) -> bool:
    if claim.get("rank") == "deprecated":
        return False
    return END_TIME not in (claim.get("qualifiers") or {})


def located_in(item: dict) -> list[str]:
    claims = (item.get("claims") or {}).get(LOCATED_IN) or []
    ids: list[str] = []
    for claim in claims:
        value = ((claim.get("mainsnak") or {}).get("datavalue") or {}).get("value") or {}
        if current_claim(claim) and value.get("id"):
            ids.append(value["id"])
    return ids


def article(title: str, request=request_json) -> dict | None:
    url = api_url(
        JAWIKI_API,
        {
            "action": "query",
            "prop": "extracts|revisions|info",
            "explaintext": "1",
            "exsectionformat": "wiki",
            "rvprop": "ids|timestamp",
            "inprop": "url",
            "redirects": "1",
            "titles": title,
        },
    )
    pages = request(url).get("query", {}).get("pages") or []
    page = pages[0] if pages else {}
    if page.get("missing") or not page.get("extract"):
        return None
    revision = (page.get("revisions") or [{}])[0]
    return {
        "title": page["title"],
        "url": JAWIKI_ARTICLE + urllib.parse.quote(page["title"].replace(" ", "_")),
        "revision": revision.get("revid"),
        "revision_time": revision.get("timestamp"),
        "history_url": JAWIKI_API.replace("api.php", "index.php")
        + "?"
        + urllib.parse.urlencode({"title": page["title"], "action": "history"}),
        "text": page["extract"],
    }


def source(source_id: str, page: dict, names: tuple[str, ...], limit: int, keep=None) -> dict | None:
    sections = text_sections.select(page["text"], names, limit if keep is None else len(page["text"]))
    text = text_sections.joined(sections)
    if keep is not None:
        text = keep(text)[:limit]
    if not text:
        return None
    return {
        "id": source_id,
        "site": "ja.wikipedia.org",
        "title": page["title"],
        "url": page["url"],
        "revision": page["revision"],
        "revision_time": page["revision_time"],
        "history_url": page["history_url"],
        "license": WIKIPEDIA_LICENSE,
        "license_url": WIKIPEDIA_LICENSE_URL,
        "sections": [" / ".join(section.path) for section in sections],
        "text": text,
        "readings": text_names.furigana(page["text"]),
    }


def area_page_source(qid: str, request) -> tuple[dict | None, dict]:
    item = entity(qid, request)
    title = jawiki_title(item)
    page = article(title, request) if title else None
    keep = text_sections.municipal
    found = source("S2", page, text_sections.AREA_SECTIONS, AREA_LIMIT, keep) if page else None
    return found, item


def ward_or_city(qid: str, request) -> tuple[dict | None, dict[str, str]]:
    found, area = area_page_source(qid, request)
    labels = label_pair(area)
    if found or not (jawiki_title(area) or "").endswith(WARD):
        return found, labels
    for parent in located_in(area):
        city_source, city = area_page_source(parent, request)
        labels |= label_pair(city)
        if city_source:
            return city_source, labels
    return None, labels


def area_source(item: dict, request=request_json) -> dict | None:
    for qid in located_in(item):
        found, labels = ward_or_city(qid, request)
        if found:
            return found | {"labels": labels}
    return None


def collect(qid: str, request=request_json) -> list[dict]:
    item = entity(qid, request)
    title = jawiki_title(item)
    page = article(title, request) if title else None
    station = source("S1", page, text_sections.STATION_SECTIONS, STATION_LIMIT) if page else None
    if station:
        station["labels"] = label_pair(item)
    area = area_source(item, request)
    return [found for found in (station, area) if found]

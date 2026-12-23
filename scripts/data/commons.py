import concurrent.futures
import json
import re
import time
from html.parser import HTMLParser
from pathlib import Path

from web import Throttle, request_json

API_URL = "https://commons.wikimedia.org/w/api.php"
BATCH = 50
LIST_WIDTH = 960
FULL_WIDTH = 1920
CATEGORY_LIMIT = 100
CATEGORY_NAMESPACE = 14
FREE_LICENSE = re.compile(r"^(CC0|Public domain|CC BY(-SA)? \d)")
MAXLAG_WAITS = (5.0, 10.0, 20.0, 40.0)
SKIPPED_CATEGORY_ERRORS = {"invalidtitle", "invalidcategory"}
AUTHORS = json.loads(Path(__file__).with_name("photo_authors.json").read_text(encoding="utf-8"))["authors"]
pause = time.sleep
REQUESTS_PER_MINUTE = 170
throttled = Throttle(request_json, 60 / REQUESTS_PER_MINUTE)


class TextAndLink(HTMLParser):
    def __init__(self) -> None:
        super().__init__()
        self.parts: list[str] = []
        self.link: str | None = None

    def handle_starttag(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
        href = dict(attrs).get("href")
        if tag == "a" and href and self.link is None:
            self.link = "https:" + href if href.startswith("//") else href

    def handle_data(self, data: str) -> None:
        self.parts.append(data)


def text_and_link(html: str | None) -> tuple[str | None, str | None]:
    if not html:
        return None, None
    parser = TextAndLink()
    parser.feed(html)
    text = " ".join("".join(parser.parts).split())
    return text or None, parser.link


JAPANESE = re.compile(r"[\u3040-\u30ff\u3400-\u9fff]")


def raw(extmetadata: dict, key: str) -> str | dict | None:
    return (extmetadata.get(key) or {}).get("value") or None


def meta(extmetadata: dict, key: str) -> str | None:
    value = raw(extmetadata, key)
    if isinstance(value, dict):
        texts = {k: v for k, v in value.items() if not k.startswith("_") and v}
        return texts.get("ja") or texts.get("en") or next(iter(texts.values()), None)
    return value


def captions(value: str | dict | None) -> tuple[str | None, str | None]:
    if isinstance(value, dict):
        ja, en = text_and_link(value.get("ja"))[0], text_and_link(value.get("en"))[0]
        if ja and not JAPANESE.search(ja):
            return None, en or ja
        return ja, en
    text, _ = text_and_link(value)
    if text and JAPANESE.search(text):
        return text, None
    return None, text


def is_free(extmetadata: dict) -> bool:
    name = meta(extmetadata, "LicenseShortName") or ""
    return bool(FREE_LICENSE.match(name)) and str(meta(extmetadata, "NonFree") or "").lower() != "true"


def clean_url(url: str) -> str:
    return url.split("?", 1)[0]


def larger_thumb(url: str, width: int) -> str | None:
    marker = f"/{LIST_WIDTH}px-"
    if width < FULL_WIDTH or marker not in url:
        return None
    return url.replace(marker, f"/{FULL_WIDTH}px-")


def credited(file: str, extmetadata: dict) -> tuple[str | None, str | None]:
    author, author_url = text_and_link(meta(extmetadata, "Artist"))
    return (author, author_url) if author else (AUTHORS.get(file), None)


def parse_page(page: dict) -> dict | None:
    infos = page.get("imageinfo") or []
    if page.get("missing") or not infos:
        return None
    info = infos[0]
    extmetadata = info.get("extmetadata") or {}
    license_name = meta(extmetadata, "LicenseShortName")
    file = page["title"].removeprefix("File:")
    author, author_url = credited(file, extmetadata)
    caption_ja, caption_en = captions(raw(extmetadata, "ImageDescription"))
    if not license_name or not author or "thumburl" not in info or not is_free(extmetadata):
        return None
    thumb = clean_url(info["thumburl"])
    return {
        "file": file,
        "url_960": thumb,
        "url_1920": larger_thumb(thumb, int(info["width"])),
        "width": int(info["width"]),
        "height": int(info["height"]),
        "caption_ja": caption_ja,
        "caption_en": caption_en,
        "author": author,
        "author_url": author_url,
        "license": license_name,
        "license_url": meta(extmetadata, "LicenseUrl"),
        "source_url": info["descriptionurl"],
    }


def batch_params(files: list[str]) -> dict[str, str]:
    return {
        "action": "query",
        "format": "json",
        "formatversion": "2",
        "prop": "imageinfo",
        "iiprop": "url|size|extmetadata",
        "iiurlwidth": str(LIST_WIDTH),
        "iiextmetadatafilter": "Artist|LicenseShortName|LicenseUrl|ImageDescription|NonFree",
        "iiextmetadatalanguage": "ja",
        "iiextmetadatamultilang": "1",
        "maxlag": "5",
        "titles": "|".join("File:" + name for name in files),
    }


def normalized_names(payload: dict) -> dict[str, str]:
    pairs = payload.get("query", {}).get("normalized", [])
    return {pair["to"].removeprefix("File:"): pair["from"].removeprefix("File:") for pair in pairs}


class CommonsError(RuntimeError):
    pass


def checked(payload: dict) -> dict:
    if "error" in payload or "query" not in payload:
        raise CommonsError(f"Commons answered without photos: {payload.get('error') or payload}")
    return payload


def ask(params: dict[str, str], request) -> dict:
    for wait in (*MAXLAG_WAITS, None):
        payload = request(API_URL, params)
        if (payload.get("error") or {}).get("code") != "maxlag" or wait is None:
            return payload
        pause(wait)
    raise RuntimeError("unreachable")


def batch_photos(files: list[str], request) -> dict[str, dict]:
    payload = checked(ask(batch_params(files), request))
    renamed = normalized_names(payload)
    found: dict[str, dict] = {}
    for page in payload.get("query", {}).get("pages", []):
        photo = parse_page(page)
        if photo:
            found[renamed.get(photo["file"], photo["file"])] = photo
    return found


def fetch_photos(files: list[str], request=request_json, workers: int = 1) -> dict[str, dict]:
    unique = sorted(set(files))
    batches = [unique[start : start + BATCH] for start in range(0, len(unique), BATCH)]
    found: dict[str, dict] = {}
    with concurrent.futures.ThreadPoolExecutor(workers) as pool:
        for part in pool.map(lambda batch: batch_photos(batch, request), batches):
            found |= part
    return found


def category_params(category: str) -> dict[str, str]:
    return {
        "action": "query",
        "format": "json",
        "formatversion": "2",
        "generator": "categorymembers",
        "gcmtitle": "Category:" + category,
        "gcmtype": "file|subcat",
        "gcmsort": "timestamp",
        "gcmdir": "desc",
        "gcmlimit": str(CATEGORY_LIMIT),
        "prop": "imageinfo",
        "iiprop": "size|mime|user",
        "maxlag": "5",
    }


def candidate(page: dict) -> dict | None:
    infos = page.get("imageinfo") or []
    if not infos:
        return None
    info = infos[0]
    return {
        "file": page["title"].removeprefix("File:"),
        "page": int(page.get("pageid") or 0),
        "width": int(info.get("width") or 0),
        "height": int(info.get("height") or 0),
        "mime": info.get("mime") or "",
        "user": info.get("user") or "",
    }


def members(payload: dict) -> dict[str, list]:
    pages = payload.get("query", {}).get("pages", [])
    found = [candidate(page) for page in pages]
    subcats = sorted(page["title"].removeprefix("Category:") for page in pages if page.get("ns") == CATEGORY_NAMESPACE)
    return {"files": sorted((item for item in found if item), key=lambda item: -item["page"]), "subcats": subcats}


def category_members(category: str, request=request_json) -> dict[str, list]:
    payload = ask(category_params(category), request)
    if (payload.get("error") or {}).get("code") in SKIPPED_CATEGORY_ERRORS:
        return {"files": [], "subcats": []}
    if "error" in payload:
        raise CommonsError(f"Commons answered without files for {category}: {payload['error']}")
    return members(payload)

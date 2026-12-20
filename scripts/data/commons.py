import re
from html.parser import HTMLParser

from web import request_json

API_URL = "https://commons.wikimedia.org/w/api.php"
BATCH = 50
LIST_WIDTH = 960
FULL_WIDTH = 1920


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


def larger_thumb(url: str, width: int) -> str | None:
    marker = f"/{LIST_WIDTH}px-"
    if width < FULL_WIDTH or marker not in url:
        return None
    return url.replace(marker, f"/{FULL_WIDTH}px-")


def parse_page(page: dict) -> dict | None:
    infos = page.get("imageinfo") or []
    if page.get("missing") or not infos:
        return None
    info = infos[0]
    extmetadata = info.get("extmetadata") or {}
    license_name = meta(extmetadata, "LicenseShortName")
    author, author_url = text_and_link(meta(extmetadata, "Artist"))
    caption_ja, caption_en = captions(raw(extmetadata, "ImageDescription"))
    if not license_name or not author or "thumburl" not in info:
        return None
    return {
        "file": page["title"].removeprefix("File:"),
        "url_960": info["thumburl"],
        "url_1920": larger_thumb(info["thumburl"], int(info["width"])),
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
        "iiextmetadatafilter": "Artist|LicenseShortName|LicenseUrl|ImageDescription",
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


def fetch_photos(files: list[str], request=request_json) -> dict[str, dict]:
    unique = sorted(set(files))
    found: dict[str, dict] = {}
    for start in range(0, len(unique), BATCH):
        payload = checked(request(API_URL, batch_params(unique[start : start + BATCH])))
        renamed = normalized_names(payload)
        for page in payload.get("query", {}).get("pages", []):
            photo = parse_page(page)
            if photo:
                found[renamed.get(photo["file"], photo["file"])] = photo
    return found

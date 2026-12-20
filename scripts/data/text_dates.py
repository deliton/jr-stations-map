import re
import unicodedata

ERAS = {"明治": 1868, "大正": 1912, "昭和": 1926, "平成": 1989, "令和": 2019}
ERA_NAMES = "|".join(ERAS)
SEPARATOR = r"(?:\s*[:\-–—]\s*|\s+)"

WESTERN_FIRST = re.compile(
    rf"^(?P<year>\d{{4}})年(?:[(（](?P<era>{ERA_NAMES})(?P<n>元|\d{{1,2}})年[)）])?"
    r"(?:(?P<month>\d{1,2})月)?(?:(?P<day>\d{1,2})日)?"
)
ERA_FIRST = re.compile(
    rf"^(?P<era>{ERA_NAMES})(?P<n>元|\d{{1,2}})年(?:[(（](?P<year>\d{{4}})年[)）])?"
    r"(?:(?P<month>\d{1,2})月)?(?:(?P<day>\d{1,2})日)?"
)
MONTH_FIRST = re.compile(r"^(?P<month>\d{1,2})月(?:(?P<day>\d{1,2})日|末|上旬|中旬|下旬|頃)?")
CONTINUATION_CHARS = 30
ENDINGS = ("。", "」", "）", ")", "】")
YEAR_IN_TEXT = re.compile(r"(\d{4})年")
ERA_IN_TEXT = re.compile(rf"({ERA_NAMES})(元|\d{{1,2}})年")


def normalize(text: str) -> str:
    return unicodedata.normalize("NFKC", text)


def era_year(era: str, number: str) -> int:
    return ERAS[era] + (1 if number == "元" else int(number)) - 1


def years_in(text: str) -> set[int]:
    plain = normalize(text)
    found = {int(year) for year in YEAR_IN_TEXT.findall(plain)}
    found.update(era_year(era, number) for era, number in ERA_IN_TEXT.findall(plain))
    return found


def heading(line: str) -> dict | None:
    for pattern in (WESTERN_FIRST, ERA_FIRST):
        match = pattern.match(line)
        if match:
            return date_parts(match, line)
    return None


def date_parts(match: re.Match, line: str) -> dict:
    parts = match.groupdict()
    era_value = era_year(parts["era"], parts["n"]) if parts.get("era") else None
    year = int(parts["year"]) if parts.get("year") else era_value
    return {
        "year": year,
        "month": int(parts["month"]) if parts.get("month") else None,
        "day": int(parts["day"]) if parts.get("day") else None,
        "era": f"{parts['era']}{parts['n']}年" if parts.get("era") else None,
        "era_ok": None if era_value is None else era_value == year,
        "rest": line[match.end() :],
    }


def body(rest: str) -> str | None:
    match = re.match(SEPARATOR, rest)
    if not match:
        return None
    text = rest[match.end() :].strip()
    return text or None


def chronology(text: str) -> list[dict]:
    events: list[dict] = []
    current: dict | None = None
    for raw in text.splitlines():
        original = raw.strip()
        line = normalize(original)
        if not line:
            continue
        parts = heading(line)
        if parts is None and current is not None:
            parts = month_line(line, current)
        if parts is None:
            continue_event(events, original)
            continue
        current = parts
        event = event_from(parts, original)
        if event:
            events.append(event)
    return events


def continue_event(events: list[dict], line: str) -> None:
    if not events or events[-1].get("continued") or line.startswith("【") or len(line) > CONTINUATION_CHARS:
        return
    if events[-1]["text"].endswith(ENDINGS) or ":" in normalize(line):
        return
    events[-1]["text"] += line
    events[-1]["quote"] += line
    events[-1]["continued"] = True


def month_line(line: str, current: dict) -> dict | None:
    match = MONTH_FIRST.match(line)
    if not match:
        return None
    return {
        "year": current["year"],
        "month": int(match["month"]),
        "day": int(match["day"]) if match["day"] else None,
        "era": current["era"],
        "era_ok": current["era_ok"],
        "rest": line[match.end() :],
    }


def event_from(parts: dict, line: str) -> dict | None:
    text = body(parts["rest"])
    if text is None:
        return None
    event = {key: parts[key] for key in ("year", "month", "day", "era", "era_ok")}
    event["text"] = text
    event["quote"] = line
    return event


def year_context(source: str, quote: str) -> set[int]:
    plain = normalize(source)
    target = normalize(quote).strip()
    position = plain.find(target)
    if position < 0:
        return set()
    own = heading(target)
    if own is not None and own["year"]:
        return {own["year"]}
    years = set() if MONTH_FIRST.match(target) else years_in(target)
    if years:
        return years
    for line in reversed(plain[:position].splitlines()):
        if heading(line.strip()):
            years.update(years_in(line))
            break
    return years


def sort_date(event: dict) -> tuple[int, int, int]:
    return (event["year"], event.get("month") or 0, event.get("day") or 0)

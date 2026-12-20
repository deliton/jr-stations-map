import re
import unicodedata

FURIGANA = re.compile(r"([\u4e00-\u9fff々〆ヶ\u30a0-\u30ffA-Za-z0-9・]{1,30})（([\u3041-\u3096ー・ ]{2,40})[、）]")
MACRON = str.maketrans("āēīōūĀĒĪŌŪâêîôûÂÊÎÔÛ", "aeiouaeiouaeiouaeiou")
KANA_NAME = re.compile(r"「([\u3041-\u3096ー]{2,20})」|[（(]([\u3041-\u3096ー]{2,20}線)[）)]")
PLACE_SUFFIX = re.compile(r"^(.+?)[- ](?:shi|chō|cho|machi|mura|son|gun)$")
WARD = re.compile(r"^(.+?)[- ]ku$")
POSSESSIVE = re.compile(r"['’]s$")
NAMED_PLACE = re.compile(r"((?:[A-Z][A-Za-zāēīōūĀĒĪŌŪâêîôû'’-]*[ ])+)(?:Village|Town|City|Ward|Prefecture|District)\b")
MACRON_WORD = re.compile(r"[A-Za-zāēīōūĀĒĪŌŪâêîôûÂÊÎÔÛ'’-]*[āēīōūĀĒĪŌŪâêîôûÂÊÎÔÛ][A-Za-zāēīōūĀĒĪŌŪâêîôûÂÊÎÔÛ'’-]*")
KANA_ROMAJI = {
    "きゃ": "kya", "きゅ": "kyu", "きょ": "kyo", "しゃ": "sha", "しゅ": "shu", "しょ": "sho",
    "ちゃ": "cha", "ちゅ": "chu", "ちょ": "cho", "にゃ": "nya", "にゅ": "nyu", "にょ": "nyo",
    "ひゃ": "hya", "ひゅ": "hyu", "ひょ": "hyo", "みゃ": "mya", "みゅ": "myu", "みょ": "myo",
    "りゃ": "rya", "りゅ": "ryu", "りょ": "ryo", "ぎゃ": "gya", "ぎゅ": "gyu", "ぎょ": "gyo",
    "じゃ": "ja", "じゅ": "ju", "じょ": "jo", "ぢゃ": "ja", "ぢゅ": "ju", "ぢょ": "jo",
    "びゃ": "bya", "びゅ": "byu", "びょ": "byo", "ぴゃ": "pya", "ぴゅ": "pyu", "ぴょ": "pyo",
    "あ": "a", "い": "i", "う": "u", "え": "e", "お": "o",
    "か": "ka", "き": "ki", "く": "ku", "け": "ke", "こ": "ko",
    "さ": "sa", "し": "shi", "す": "su", "せ": "se", "そ": "so",
    "た": "ta", "ち": "chi", "つ": "tsu", "て": "te", "と": "to",
    "な": "na", "に": "ni", "ぬ": "nu", "ね": "ne", "の": "no",
    "は": "ha", "ひ": "hi", "ふ": "fu", "へ": "he", "ほ": "ho",
    "ま": "ma", "み": "mi", "む": "mu", "め": "me", "も": "mo",
    "や": "ya", "ゆ": "yu", "よ": "yo",
    "ら": "ra", "り": "ri", "る": "ru", "れ": "re", "ろ": "ro",
    "わ": "wa", "ゐ": "i", "ゑ": "e", "を": "o", "ん": "n",
    "が": "ga", "ぎ": "gi", "ぐ": "gu", "げ": "ge", "ご": "go",
    "ざ": "za", "じ": "ji", "ず": "zu", "ぜ": "ze", "ぞ": "zo",
    "だ": "da", "ぢ": "ji", "づ": "zu", "で": "de", "ど": "do",
    "ば": "ba", "び": "bi", "ぶ": "bu", "べ": "be", "ぼ": "bo",
    "ぱ": "pa", "ぴ": "pi", "ぷ": "pu", "ぺ": "pe", "ぽ": "po",
    "ぁ": "a", "ぃ": "i", "ぅ": "u", "ぇ": "e", "ぉ": "o", "ゔ": "vu",
}  # fmt: skip


def hiragana(text: str) -> str:
    return "".join(chr(ord(c) - 0x60) if "ァ" <= c <= "ヶ" else c for c in text)


def romaji(kana: str) -> str:
    text = hiragana(kana).replace(" ", "").replace("・", "")
    out: list[str] = []
    index = 0
    while index < len(text):
        pair = text[index : index + 2]
        if pair in KANA_ROMAJI:
            out.append(KANA_ROMAJI[pair])
            index += 2
            continue
        char = text[index]
        out.append(char if char in "っー" else KANA_ROMAJI.get(char, ""))
        index += 1
    return finish("".join(out))


def finish(text: str) -> str:
    text = re.sub(r"っ([a-z])", lambda match: match.group(1) * 2 if match.group(1) != "c" else "tc", text)
    text = re.sub(r"([aeiou])ー", r"\1\1", text)
    return text.replace("っ", "").replace("ー", "")


def fold(text: str) -> str:
    plain = unicodedata.normalize("NFKC", text).translate(MACRON).lower()
    plain = re.sub(r"[^a-z]", "", plain)
    for long_vowel, short in (("ou", "o"), ("oo", "o"), ("uu", "u"), ("aa", "a"), ("ii", "i"), ("ee", "e")):
        plain = plain.replace(long_vowel, short)
    return plain


SUFFIXES = (
    ("えき", "station"),
    ("けん", "prefecture"),
    ("し", "city"),
    ("く", "ward"),
    ("ちょう", "town"),
    ("まち", "town"),
    ("むら", "village"),
    ("せん", "line"),
    ("じんじゃ", "shrine"),
    ("じょう", "castle"),
    ("こうえん", "park"),
)
PLACE_EN = {"北海道": "Hokkaido"}
SHORT_MIN = 2
JR_SHORT = {
    "jr-hokkaido": "JR北海道",
    "jr-east": "JR東日本",
    "jr-central": "JR東海",
    "jr-west": "JR西日本",
    "jr-shikoku": "JR四国",
    "jr-kyushu": "JR九州",
}


def same_reading(english: str, kana: str) -> bool:
    if not english.strip():
        return False
    target = fold(english)
    if target == fold(romaji(kana)):
        return True
    plain_kana = hiragana(kana)
    return any(
        plain_kana.endswith(ending) and target == fold(romaji(plain_kana[: -len(ending)])) + word
        for ending, word in SUFFIXES
    )


def furigana(text: str) -> dict[str, str]:
    found: dict[str, str] = {}
    for name, kana in FURIGANA.findall(unicodedata.normalize("NFC", text)):
        found.setdefault(name, kana.replace(" ", ""))
    return found


def plain(text: str) -> str:
    return text.replace("\u2010", "-").replace("\u2011", "-")


def macron_words(text: str) -> set[str]:
    return {POSSESSIVE.sub("", word) for word in MACRON_WORD.findall(plain(text))}


def operator_labels(operators: list[dict]) -> list[dict]:
    short = [
        {"name_ja": JR_SHORT[item["id"]], "name_en": item["name_en"]} for item in operators if item["id"] in JR_SHORT
    ]
    return [*operators, *short]


def area_labels(station: dict) -> list[dict]:
    pairs = [
        (station.get("prefecture_ja"), station.get("prefecture_en")),
        (station.get("city_ja"), station.get("city_en")),
    ]
    return [{"name_ja": ja, "name_en": PLACE_EN.get(ja, place_en(en))} for ja, en in pairs if ja and en]


def place_en(english: str) -> str:
    parts = []
    for part in english.split(", "):
        if ward := WARD.match(part):
            parts.append(f"{ward.group(1)} Ward")
        elif town := PLACE_SUFFIX.match(part):
            parts.append(town.group(1))
        else:
            parts.append(part)
    return ", ".join(parts)


def short_station(item: dict) -> dict | None:
    ja, en = item.get("name_ja") or "", item.get("name_en") or ""
    if not ja.endswith("駅") or not en.endswith(" Station") or len(ja) < SHORT_MIN + 1:
        return None
    return {"name_ja": ja.removesuffix("駅"), "name_en": en.removesuffix(" Station")}


def labels(stations: list[dict], lines: list[dict], operators: list[dict] | None = None) -> dict[str, str]:
    seen: dict[str, set[str]] = {}
    shorts = [found for station in stations if (found := short_station(station))]
    areas = [pair for station in stations for pair in area_labels(station)]
    for item in [*stations, *shorts, *areas, *lines, *operator_labels(operators or [])]:
        if item.get("name_ja") and item.get("name_en"):
            seen.setdefault(item["name_ja"], set()).add(plain(item["name_en"]))
    return {name: next(iter(english)) for name, english in seen.items() if len(english) == 1}


def station_labels(station: dict) -> dict[str, str]:
    return {pair["name_ja"]: plain(pair["name_en"]) for pair in area_labels(station)}


def table(texts: list[str], sources: list[dict], labels: dict[str, str]) -> dict[str, dict]:
    joined = "\n".join(texts)
    entries: dict[str, dict] = {}
    found = dict(labels)
    for source in sources:
        found |= source.get("labels", {})
    for name, english in found.items():
        if name in joined:
            entries[name] = {"ja": name, "en": plain(english), "kana": None}
    for source in sources:
        for name, kana in source.get("readings", {}).items():
            if name in joined and name not in entries:
                entries[name] = {"ja": name, "en": None, "kana": kana}
    for quoted, line in KANA_NAME.findall(joined):
        name = quoted or line
        entries.setdefault(name, {"ja": name, "en": None, "kana": hiragana(name)})
    return entries


def named_places(text: str) -> list[list[str]]:
    return [match.split()[-1:] for match in NAMED_PLACE.findall(plain(text))]

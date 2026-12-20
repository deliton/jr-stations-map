import re
import unicodedata

PAIRS = {
    "きゃ": "kya",
    "きゅ": "kyu",
    "きょ": "kyo",
    "しゃ": "sha",
    "しゅ": "shu",
    "しょ": "sho",
    "ちゃ": "cha",
    "ちゅ": "chu",
    "ちょ": "cho",
    "にゃ": "nya",
    "にゅ": "nyu",
    "にょ": "nyo",
    "ひゃ": "hya",
    "ひゅ": "hyu",
    "ひょ": "hyo",
    "みゃ": "mya",
    "みゅ": "myu",
    "みょ": "myo",
    "りゃ": "rya",
    "りゅ": "ryu",
    "りょ": "ryo",
    "ぎゃ": "gya",
    "ぎゅ": "gyu",
    "ぎょ": "gyo",
    "じゃ": "ja",
    "じゅ": "ju",
    "じょ": "jo",
    "びゃ": "bya",
    "びゅ": "byu",
    "びょ": "byo",
    "ぴゃ": "pya",
    "ぴゅ": "pyu",
    "ぴょ": "pyo",
    "てぃ": "ti",
    "でぃ": "di",
    "ふぁ": "fa",
    "ふぃ": "fi",
    "ふぇ": "fe",
    "ふぉ": "fo",
    "うぃ": "wi",
    "うぇ": "we",
    "うぉ": "wo",
    "ゔぁ": "va",
    "ゔぃ": "vi",
    "ゔぇ": "ve",
    "ゔぉ": "vo",
    "しぇ": "she",
    "じぇ": "je",
    "ちぇ": "che",
}
SINGLE = dict(
    zip(
        "あいうえおかきくけこさしすせそたちつてとなにぬねのはひふへほまみむめもやゆよらりるれろわをがぎぐげご"
        "ざじずぜぞだぢづでどばびぶべぼぱぴぷぺぽゔぁぃぅぇぉ",
        [
            "a",
            "i",
            "u",
            "e",
            "o",
            "ka",
            "ki",
            "ku",
            "ke",
            "ko",
            "sa",
            "shi",
            "su",
            "se",
            "so",
            "ta",
            "chi",
            "tsu",
            "te",
            "to",
            "na",
            "ni",
            "nu",
            "ne",
            "no",
            "ha",
            "hi",
            "fu",
            "he",
            "ho",
            "ma",
            "mi",
            "mu",
            "me",
            "mo",
            "ya",
            "yu",
            "yo",
            "ra",
            "ri",
            "ru",
            "re",
            "ro",
            "wa",
            "o",
            "ga",
            "gi",
            "gu",
            "ge",
            "go",
            "za",
            "ji",
            "zu",
            "ze",
            "zo",
            "da",
            "ji",
            "zu",
            "de",
            "do",
            "ba",
            "bi",
            "bu",
            "be",
            "bo",
            "pa",
            "pi",
            "pu",
            "pe",
            "po",
            "vu",
            "a",
            "i",
            "u",
            "e",
            "o",
        ],
        strict=True,
    )
)
LONG = {"a": "ā", "i": "ī", "u": "ū", "e": "ē", "o": "ō"}
SUFFIX = "えき"
LATIN = re.compile(r"^[a-zāīūēō' -]+$")


def hiragana(text: str) -> str:
    folded = unicodedata.normalize("NFKC", text)
    return "".join(chr(ord(c) - 0x60) if "ァ" <= c <= "ヶ" else c for c in folded)


def syllables(kana: str) -> list[str]:
    result = []
    index = 0
    while index < len(kana):
        pair = kana[index : index + 2]
        if pair in PAIRS:
            result.append(PAIRS[pair])
            index += 2
            continue
        result.append(SINGLE.get(kana[index], kana[index]))
        index += 1
    return result


def join(parts: list[str]) -> str:
    text = ""
    double = False
    for index, part in enumerate(parts):
        following = parts[index + 1] if index + 1 < len(parts) else ""
        if part == "っ":
            double = True
            continue
        if part == "ん":
            part = "m" if following[:1] in ("b", "m", "p") else "n'" if following[:1] in tuple("aiueoy") else "n"
        elif double:
            part = ("t" if part.startswith("ch") else part[0]) + part
        double = False
        text = lengthen(text, part)
    return text


def lengthen(text: str, part: str) -> str:
    last = text[-1:]
    if part == "ー" and last in LONG:
        return text[:-1] + LONG[last]
    if (last, part) in (("o", "u"), ("o", "o"), ("u", "u")):
        return text[:-1] + LONG[last]
    return text + part


def romanize(kana: str | None) -> str | None:
    if not kana:
        return None
    reading = hiragana(kana.strip())
    suffix = reading.endswith(SUFFIX) and len(reading) > len(SUFFIX)
    base = reading[: -len(SUFFIX)] if suffix else reading
    words = join(syllables(base))
    if not LATIN.match(words):
        return None
    words = words[0].upper() + words[1:]
    return f"{words}-eki" if suffix else words

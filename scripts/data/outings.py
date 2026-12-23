import re

import romaji
import transfers
from geo import distance_km

CATEGORIES = {
    "roadside": ("roadside station",),
    "leisure": ("zoo", "public aquarium", "amusement park", "ski resort"),
    "onsen": ("onsen",),
    "park": ("park",),
    "nature": ("waterfall", "lake", "beach", "seaside resort", "cape", "canyon", "cave", "remarkable tree"),
    "historic": ("archaeological site", "kofun", "kominka", "historic house"),
}
EXCLUDED = {
    "park": ("protected area", "sports park", "cemetery"),
    "nature": ("irrigation reservoir", "dam", "salt evaporation pond"),
}
DESIGNATED = frozenset({"historic"})
SMALL_MUSEUM = "museum"
NEARBY_KIND = 1
LAST_RESORT = 2
LONGEST_STEM = 8
CHECKED_OPEN = frozenset({"museum", "food", "view", "garden"})
NO_ARTICLE = {"categories": [], "intro": ""}

CASTLE_PARK_M = 300

NOT_A_TRIP = {
    "park": re.compile(r"霊園|墓地|墓園|児童公園|児童遊園|街区公園|運動公園|運動場|スポーツ|グラウンド|グランド"),
    "nature": re.compile(r"調節池|調整池|配水池"),
    "onsen": re.compile(r"休館|休業|閉館"),
}
ENDED_CATEGORY = re.compile(
    r"^\d{4}年(代)?廃止の|^廃止された施設|^現存しない(温泉|著名な)|^かつて存在した|"
    r"^日本の.*[(（](廃止|閉園)[)）]$|廃墟"
)
ENDED_DEFINITION = re.compile(r"(にあった|存在した|存在していた|営業していた|未完成の)[^。]*$")
ENDED_NOTE = re.compile(r"(営業)?休止の状態|(休館|休園|休業)中(?!となっていた|だった)|廃止となる|全て廃業|すべて廃業")
READING = r"\s*[（(]\s*([\u3041-\u3096\u30a1-\u30faー・ 　]{2,60}?)\s*[、，,）)／/;；:：]"
MUNICIPALITY = re.compile(r"[市町村]|[都道府県]立")
LOANWORD = re.compile(r"[\u30a1-\u30fa]")
NOTE_SENTENCES = 6
ENDINGS = (
    ("総合公園", "そうごうこうえん", "{} General Park"),
    ("中央公園", "ちゅうおうこうえん", "{} Central Park"),
    ("海浜公園", "かいひんこうえん", "{} Seaside Park"),
    ("森林公園", "しんりんこうえん", "{} Forest Park"),
    ("自然公園", "しぜんこうえん", "{} Nature Park"),
    ("緑地公園", "りょくちこうえん", "{} Green Park"),
    ("公園", "こうえん", "{} Park"),
    ("植物園", "しょくぶつえん", "{} Botanical Garden"),
    ("動物園", "どうぶつえん", "{} Zoo"),
    ("水族館", "すいぞくかん", "{} Aquarium"),
    ("スキー場", "すきーじょう", "{} Ski Resort"),
    ("温泉郷", "おんせんきょう", "{} Onsen"),
    ("温泉", "おんせん", "{} Onsen"),
    ("海水浴場", "かいすいよくじょう", "{} Beach"),
    ("古墳群", "こふんぐん", "{} Kofun Group"),
    ("古墳", "こふん", "{} Kofun"),
    ("遺跡", "いせき", "{} Site"),
    ("貝塚", "かいづか", "{} Shell Mound"),
    ("住宅", "じゅうたく", "{} House"),
    ("緑地", "りょくち", "{} Green Space"),
    ("の滝", "のたき", "{} Falls"),
    ("湖", "こ", "Lake {}"),
    ("稲荷神社", "いなりじんじゃ", "{} Inari Shrine"),
    ("八幡神社", "はちまんじんじゃ", "{} Hachiman Shrine"),
    ("神社", "じんじゃ", "{} Shrine"),
    ("天満宮", "てんまんぐう", "{} Tenmangū"),
    ("八幡宮", "はちまんぐう", "{} Hachimangū"),
    ("大社", "たいしゃ", "{} Taisha"),
    ("廃寺", "はいじ", "{} Temple Site"),
    ("寺", "でら", "{}-dera Temple"),
    ("寺", "じ", "{}-ji Temple"),
    ("院", "いん", "{}-in Temple"),
    ("庵", "あん", "{}-an Temple"),
    ("城", "じょう", "{} Castle"),
    ("庭園", "ていえん", "{} Garden"),
)
ROADSIDE = ("道の駅", "みちのえき", "Roadside Station {}")


def ended(categories: list[str], intro: str) -> bool:
    if any(ENDED_CATEGORY.search(name) for name in categories):
        return True
    sentences = [part for part in intro.replace("\n", "。").split("。") if part.strip()]
    if sentences and ENDED_DEFINITION.search(sentences[0]):
        return True
    return any(ENDED_NOTE.search(part) for part in sentences[:NOTE_SENTENCES])


def reading(name: str, intro: str) -> str | None:
    found = re.search(re.escape(name) + READING, intro.split("。")[0])
    return re.sub(r"\s", "", found.group(1)) if found else None


def stem_name(name: str, kana: str) -> tuple[str, str]:
    opening, spoken, pattern = ROADSIDE
    if name.startswith(opening) and kana.startswith(spoken):
        return kana.removeprefix(spoken), pattern
    for ending, spoken, pattern in ENDINGS:
        if name.endswith(ending) and kana.endswith(spoken):
            return kana.removesuffix(spoken), pattern
    return "", "{}"


def english_name(name: str, kana: str | None) -> str | None:
    if not kana or MUNICIPALITY.search(name):
        return None
    stem, pattern = stem_name(name, kana.replace("スキー", "すきー"))
    if not stem or len(stem) > LONGEST_STEM or LOANWORD.search(stem):
        return None
    words = romaji.romanize(stem)
    return pattern.format(words) if words else None


def without_qualifier(name: str | None) -> str | None:
    return (transfers.QUALIFIER.sub("", name).strip() or name) if name else name


def latin(name: str) -> str | None:
    return name if name.isascii() else None


def described(place: dict, article: dict) -> dict:
    name = without_qualifier(place["name_ja"])
    kana = place["name_kana"] or reading(name, article["intro"])
    english = without_qualifier(place["name_en"]) or english_name(name, kana) or latin(name)
    founded = None if place["category"] == "nature" else place["founded"]
    return place | {"name_ja": name, "name_kana": kana, "name_en": english, "founded": founded}


def castle_park(place: dict, castles: list[dict]) -> bool:
    if place["category"] != "park":
        return False
    here = (place["lat"], place["lon"])
    return any(
        castle["name_ja"].split(" ")[0] in place["name_ja"]
        and distance_km(here, (castle["lat"], castle["lon"])) * 1000 <= CASTLE_PARK_M
        for castle in castles
    )


def worth_a_trip(place: dict, articles: dict[str, dict]) -> bool:
    unfit = NOT_A_TRIP.get(place["category"])
    if unfit and unfit.search(place["name_ja"]):
        return False
    if place["tier"] == LAST_RESORT:
        return True
    article = articles.get(place["article"])
    return article is not None and not ended(article["categories"], article["intro"])


def checked(places: list[dict], articles: dict[str, dict], castles: list[dict] = ()) -> list[dict]:
    kept = [place for place in places if worth_a_trip(place, articles) and not castle_park(place, castles)]
    return [described(place, articles[place["article"]]) if place["article"] else place for place in kept]


def needs_article(place: dict) -> bool:
    return place["category"] in CHECKED_OPEN or not (place["name_en"] or place["name_kana"])


def known(places: list[dict], articles: dict[str, dict], still_open: frozenset[str] = frozenset()) -> list[dict]:
    result = []
    for place in places:
        article = articles.get(place["article"], NO_ARTICLE)
        checked_open = place["category"] in CHECKED_OPEN and place["id"] not in still_open
        if not (checked_open and ended(article["categories"], article["intro"])):
            result.append(described(place, article))
    return result

import re

KINDS = (
    (r"臨済宗.*寺院", "Rinzai Zen temple"),
    (r"曹洞宗.*寺院", "Sōtō Zen temple"),
    (r"黄檗宗.*寺院", "Ōbaku Zen temple"),
    (r"日蓮正宗.*寺院", "Nichiren Shōshū temple"),
    (r"日蓮.*寺院|法華宗.*寺院", "Nichiren Buddhist temple"),
    (r"浄土真宗.*寺院|真宗.*寺院", "Jōdo Shinshū temple"),
    (r"浄土宗.*寺院", "Jōdo-shū temple"),
    (r"真言.*寺院", "Shingon Buddhist temple"),
    (r"天台.*寺院", "Tendai Buddhist temple"),
    (r"時宗.*寺院", "Ji-shū temple"),
    (r"寺院?跡|寺の跡|廃寺", "Site of a former temple"),
    (r"寺|塔頭|仏堂|地蔵堂|観音堂|薬師堂", "Buddhist temple"),
    (r"稲荷神社", "Inari shrine"),
    (r"神社|摂社|末社|神宮", "Shinto shrine"),
    (r"水族館", "Aquarium"),
    (r"動物園|動物公園", "Zoo"),
    (r"薬用植物園", "Medicinal plant garden"),
    (r"植物園", "Botanical garden"),
    (r"遊園地", "Amusement park"),
    (r"フードテーマパーク", "Food theme park"),
    (r"テーマパーク", "Theme park"),
    (r"スキー場", "Ski resort"),
    (r"リゾート", "Resort"),
    (r"美術館", "Art museum"),
    (r"企業博物館", "Corporate museum"),
    (r"歴史博物館|歴史資料館|郷土資料館|民俗資料館|郷土館|郷土博物館", "Local history museum"),
    (r"埋蔵文化財", "Archaeology center"),
    (r"文学館", "Literature museum"),
    (r"科学館|科学博物館", "Science museum"),
    (r"記念館", "Memorial museum"),
    (r"博物館|資料館|ミュージアム", "Museum"),
    (r"展示施設|展示館|体験施設|学習施設|ギャラリー", "Exhibition facility"),
    (r"海水浴場|浜$|海浜$", "Beach"),
    (r"岬", "Cape"),
    (r"滝", "Waterfall"),
    (r"渓谷|峡谷", "Gorge"),
    (r"鍾乳洞|海食洞|洞窟|風穴", "Cave"),
    (r"湖|ため池|沼", "Lake"),
    (r"桜|サクラ|ザクラ", "Notable cherry tree"),
    (r"[杉松樟]|スギ|マツ|イチョウ|銀杏|巨木|巨樹|古木|の木|ノキ", "Notable tree"),
    (r"そば|蕎麦", "Soba restaurant"),
    (r"鰻|うなぎ", "Eel restaurant"),
    (r"とんかつ", "Tonkatsu restaurant"),
    (r"喫茶", "Café"),
    (r"中華料理|中国料理", "Chinese restaurant"),
    (r"洋食", "Western-style restaurant"),
    (r"旅館", "Inn"),
    (r"料亭", "Traditional Japanese restaurant"),
    (r"飲食店|レストラン|料理", "Restaurant"),
    (r"市場", "Market"),
    (r"道の駅", "Roadside station"),
    (r"入浴施設", "Hot spring bathhouse"),
    (r"温泉", "Hot spring"),
    (r"展望", "Observation deck"),
    (r"塔|タワー", "Tower"),
    (r"日本庭園|庭園", "Garden"),
    (r"公園", "Park"),
    (r"前方後円墳", "Keyhole-shaped burial mound"),
    (r"円墳|古墳$", "Burial mound"),
    (r"古墳群", "Group of burial mounds"),
    (r"天然記念物", "Natural monument"),
    (r"住宅|邸宅|旧宅|旧居|古民家|民家|異人館|山荘", "Historic house"),
    (r"遺跡|史跡|遺構", "Historic site"),
    (r"建造物|建築|建物", "Historic building"),
)
CATEGORY_KINDS = {
    "temple": "Buddhist temple",
    "shrine": "Shinto shrine",
    "castle": "Castle",
    "garden": "Garden",
    "view": "Viewpoint",
    "museum": "Museum",
    "food": "Place to eat",
    "roadside": "Roadside station",
    "leisure": "Leisure facility",
    "onsen": "Hot spring",
    "park": "Park",
    "nature": "Natural sight",
    "historic": "Historic site",
}
OWN_KINDS = {
    "temple": r"temple",
    "shrine": r"shrine",
    "museum": r"[Mm]useum|center|facility",
    "roadside": r"Roadside",
    "onsen": r"Hot spring",
    "garden": r"[Gg]arden",
    "nature": r"",
}
ANYWHERE = r"^(?!Notable)"
CASTLE_RUIN = re.compile(r"跡|にあった|かつて|存在した|城館|の館")
PLACE_PART = re.compile(
    r"^.*?(にある|にあった|に存在した|に所在する|に位置する|に生育する|に広がる|にまたがる|[都道府県市区町村](に|の|内の))"
)


def tail(summary: str) -> str:
    return PLACE_PART.sub("", summary.split("。")[0])


def kind(place: dict) -> str:
    category = place["category"]
    if category == "castle":
        return "Site of a former castle" if CASTLE_RUIN.search(place["summary_ja"]) else "Castle"
    text = tail(place["summary_ja"])
    allowed = OWN_KINDS.get(category, ANYWHERE)
    found = (english for pattern, english in KINDS if re.search(pattern, text) and re.search(allowed, english))
    return next(found, CATEGORY_KINDS[category])


def where(city: str | None, prefecture: str | None) -> str:
    if city and prefecture and prefecture.split(" ")[0] == city.split(", ")[-1]:
        return city
    return ", ".join(part for part in (city, prefecture) if part)


def summary(place: dict, prefecture_en: str | None) -> str | None:
    if place["summary_en"] or not place["summary_ja"]:
        return place["summary_en"]
    location = where(place["city_en"], prefecture_en)
    return f"{kind(place)} in {location}" if location else kind(place)

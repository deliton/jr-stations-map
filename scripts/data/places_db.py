PLACE_COLUMNS = (
    "id",
    "category",
    "name_ja",
    "name_en",
    "name_formal",
    "city_ja",
    "city_en",
    "lat",
    "lon",
    "founded",
    "height_m",
    "heritage",
    "summary_ja",
    "summary_en",
    "website",
    "osm_id",
    "qid",
    "source",
    "license",
)
LICENSES = {"wikidata": "CC0-1.0", "openstreetmap": "ODbL-1.0"}
LINK_COLUMNS = ("station_id", "place_id", "distance_m", "walk_min", "via_station_id", "stops", "rank", "ferry_min")


def place_row(place: dict) -> tuple:
    return (
        place["id"],
        place["category"],
        place["name_ja"],
        place["name_en"],
        place["name_formal_ja"],
        place["city_ja"],
        place["city_en"],
        place["lat"],
        place["lon"],
        place["founded"],
        place["height_m"],
        place["heritage"],
        place["summary_ja"],
        place["summary_en"],
        place["website"],
        place["osm_id"],
        place["qid"],
        place["source"],
        LICENSES[place["source"]],
    )


def rows(data: dict) -> dict[str, list[tuple]]:
    return {
        "place": [place_row(place) for place in data["places"]],
        "station_place": [tuple(link.get(column) for column in LINK_COLUMNS) for link in data["station_places"]],
    }

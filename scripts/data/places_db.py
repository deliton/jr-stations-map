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
    "qid",
    "source",
    "license",
)
LINK_COLUMNS = ("station_id", "place_id", "distance_m", "walk_min", "via_station_id", "stops", "rank")


def place_row(place: dict, license_name: str) -> tuple:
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
        place["id"],
        "wikidata",
        license_name,
    )


def rows(data: dict, license_name: str) -> dict[str, list[tuple]]:
    return {
        "place": [place_row(place, license_name) for place in data["places"]],
        "station_place": [tuple(link[column] for column in LINK_COLUMNS) for link in data["station_places"]],
    }

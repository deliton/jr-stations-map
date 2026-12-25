package net.sakurabit.japanstationmap.core.data

internal class PlaceQueries(
    private val database: StationConnection,
    private val cache: LibraryCache,
    private val stations: StationQueries,
    private val history: HistoryQueries,
) {
    private fun column(name: String, table: String, prefix: String = ""): String {
        val columns = cache.value(LibraryKey.Columns(table)) { database.columns(table) }
        return if (name in columns) prefix + name else "NULL"
    }

    private fun ferryColumn(): String = column("ferry_min", "station_place", "sp.")

    fun cityColumns(): String = "${column("city_ja", "place")}, ${column("city_en", "place")}"

    fun near(stationId: String): List<PlaceSummary> {
        val sql = """
            SELECT p.id, p.category, p.name_ja, p.name_en, p.lat, p.lon, sp.distance_m, sp.walk_min, sp.stops,
            v.name_ja, v.name_en, ph.id, ph.caption_ja, ph.caption_en, ph.url_960, ph.url_1920, ph.width, ph.height,
            ph.author, ph.license, ph.source_url, ${ferryColumn()}
            FROM station_place sp JOIN place p ON p.id = sp.place_id
            LEFT JOIN station v ON v.id = sp.via_station_id
            LEFT JOIN photo ph ON ph.owner_type = 'place' AND ph.owner_id = p.id
            AND ph.position = (SELECT MIN(position) FROM photo WHERE owner_type = 'place' AND owner_id = p.id)
            WHERE sp.station_id = ?1 ORDER BY sp.rank, p.id
        """
        return database.rows(sql, listOf(stationId), ::summary)
    }

    private fun summary(row: StationRow): PlaceSummary = PlaceSummary(
        id = row.text(0),
        category = row.text(1),
        name = LocalizedText.of(row.text(2), row.optionalText(3)),
        coordinate = Coordinate(row.real(4), row.real(5)),
        meters = row.integer(6),
        walkMinutes = row.integer(7),
        stops = row.optionalInteger(8),
        via = row.optionalText(9)?.let { LocalizedText.of(it, row.optionalText(10)) },
        ferryMinutes = row.optionalInteger(21),
        photo = StationQueries.photo(row, first = 11),
    )

    fun place(id: String): PlaceDetail? {
        val sql = """
            SELECT id, category, name_ja, name_en, name_formal, ${cityColumns()}, lat, lon, founded, height_m,
            heritage, summary_ja, summary_en, history_ja_md, history_en_md, notes_ja_md, notes_en_md,
            ${column("website", "place")}, ${column("source", "place")} FROM place WHERE id = ?1
        """
        return database.first(sql, listOf(id), ::detail)?.copy(
            photos = stations.photos("place", id),
            stations = nearestStations(id),
            sources = history.sources("place", id),
        )
    }

    private fun detail(row: StationRow): PlaceDetail {
        val text = { column: Int -> LocalizedText.either(row.optionalText(column), row.optionalText(column + 1)) }
        return PlaceDetail(
            id = row.text(0),
            category = row.text(1),
            name = LocalizedText.of(row.text(2), row.optionalText(3)),
            formalName = row.optionalText(4),
            city = text(5),
            coordinate = Coordinate(row.real(7), row.real(8)),
            founded = row.optionalText(9),
            heightMeters = row.optionalReal(10),
            heritage = row.optionalText(11),
            summary = text(12),
            history = text(14),
            notes = text(16),
            website = row.optionalText(18)?.let(WebAddress::website),
            dataSource = row.optionalText(19),
        )
    }

    private fun nearestStations(placeId: String): List<PlaceStation> {
        val sql = """
            SELECT ${StationQueries.COLUMNS}, sp.walk_min, ${ferryColumn()} FROM station_place sp
            JOIN station s ON s.id = sp.station_id WHERE sp.place_id = ?1 AND sp.via_station_id IS NULL
            ORDER BY sp.distance_m, s.id LIMIT 3
        """
        return database.rows(sql, listOf(placeId)) { row ->
            PlaceStation(StationQueries.summary(row), row.integer(8), row.optionalInteger(9))
        }
    }

    fun onMap(layer: PinLayer, area: StationArea, limit: Int): List<MapPlaceRecord> {
        val bounds = listOf(area.south, area.north, area.west, area.east)
        val sights = PlaceKind.sightCategories
        val filter = sights.indices.joinToString(", ") { "?${bounds.size + 1 + it}" }
        val sql = """
            SELECT p.id, p.category, p.lat, p.lon, p.name_ja, p.name_en, p.heritage IS NOT NULL,
            (SELECT MIN(walk_min) FROM station_place WHERE place_id = p.id) AS walk
            FROM place p WHERE p.lat BETWEEN ?1 AND ?2 AND p.lon BETWEEN ?3 AND ?4
            AND p.category ${if (layer == PinLayer.Sights) "IN" else "NOT IN"} ($filter)
            ORDER BY p.heritage IS NULL,
            (SELECT COUNT(*) FROM photo WHERE owner_type = 'place' AND owner_id = p.id) DESC, walk, p.id
            LIMIT $limit
        """
        return database.rows(sql, bounds + sights) { row ->
            MapPlaceRecord(
                id = row.text(0),
                category = row.text(1),
                name = LocalizedText.of(row.text(4), row.optionalText(5)),
                coordinate = Coordinate(row.real(2), row.real(3)),
                isLandmark = row.integer(6) == 1,
                walkMinutes = row.optionalInteger(7),
            )
        }
    }
}

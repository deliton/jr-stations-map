package net.sakurabit.japanstationmap.core.data

internal class SearchQueries(
    private val database: StationConnection,
    private val lines: LineQueries,
    private val places: PlaceQueries,
) {
    fun search(query: String): SearchResults {
        val search = SearchQuery(query)
        val values = listOf(search.match, search.text, search.kana, SearchQuery.LIMIT)
        val stations = stations(values)
        return SearchResults(
            query = query,
            stations = stations,
            lines = lines(values),
            places = places(values),
            stationLines = lines.serving(stations.map { it.id }),
        )
    }

    private fun stations(values: List<Any>): List<StationSummary> {
        val sql = """
            SELECT ${StationQueries.COLUMNS} FROM station s
            WHERE s.status = 'open' AND s.parent_id IS NULL AND (
                s.id IN (SELECT station_id FROM station_search WHERE station_search MATCH ?1)
                OR s.name_ja LIKE '%' || ?2 || '%' OR s.name_kana LIKE '%' || ?3 || '%'
            )
            ORDER BY s.name_ja = ?2 OR s.name_ja = ?2 || '駅' DESC,
                s.name_ja LIKE ?2 || '%' OR s.name_en LIKE ?2 || '%' OR s.name_kana LIKE ?3 || '%' DESC,
                length(s.name_ja), s.id
            LIMIT ?4
        """
        return database.rows(sql, values) { StationQueries.summary(it) }
    }

    private fun lines(values: List<Any>): List<LineSummary> {
        val sql = """
            SELECT ${LineQueries.COLUMNS} FROM ${LineQueries.TABLES}
            WHERE l.id IN (SELECT line_id FROM line_search WHERE line_search MATCH ?1)
                OR l.name_ja LIKE '%' || ?2 || '%' OR l.name_ja LIKE '%' || ?3 || '%'
            ORDER BY l.name_ja = ?2 OR l.name_en = ?2 DESC,
                l.name_ja LIKE ?2 || '%' OR l.name_en LIKE ?2 || '%' DESC,
                l.name_kind = 'official', l.kind, length(l.name_ja), l.name_ja, l.id
            LIMIT ?4
        """
        return database.rows(sql, values) { LineQueries.line(it) }
    }

    private fun places(values: List<Any>): List<PlaceSearchHit> {
        val sql = """
            SELECT p.id, p.category, p.name_ja, p.name_en, ${places.cityColumns()}, p.lat, p.lon FROM place p
            WHERE p.id IN (SELECT place_id FROM place_search WHERE place_search MATCH ?1)
                OR p.name_ja LIKE '%' || ?2 || '%' OR p.name_formal LIKE '%' || ?2 || '%'
                OR p.name_ja LIKE '%' || ?3 || '%'
            ORDER BY p.name_ja = ?2 OR p.name_en = ?2 DESC,
                p.name_ja LIKE ?2 || '%' OR p.name_en LIKE ?2 || '%' DESC,
                length(p.name_ja), p.id
            LIMIT ?4
        """
        return database.rows(sql, values) { row ->
            PlaceSearchHit(
                id = row.text(0),
                category = row.text(1),
                name = LocalizedText.of(row.text(2), row.optionalText(3)),
                city = LocalizedText.either(row.optionalText(4), row.optionalText(5)),
                coordinate = Coordinate(row.real(6), row.real(7)),
            )
        }
    }
}

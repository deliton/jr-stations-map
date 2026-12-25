package net.sakurabit.japanstationmap.core.data

internal class StationQueries(private val database: StationConnection) {
    fun dataset(): DatasetInfo {
        val meta = database.rows("SELECT key, value FROM dataset_meta") { it.text(0) to it.text(1) }.toMap()
        return DatasetInfo(
            schemaVersion = database.userVersion,
            fetchedOn = meta["fetched_on"],
            stationCount = count("SELECT COUNT(*) FROM station WHERE status = 'open' AND parent_id IS NULL"),
            placeCount = count("SELECT COUNT(*) FROM place"),
        )
    }

    private fun count(sql: String): Int = database.rows(sql) { it.integer(0) }.sum()

    fun station(id: String): StationDetail? {
        val sql = """
            SELECT $COLUMNS, s.prefecture_ja, s.prefecture_en, s.opened_on, s.building_year, s.about_ja, s.about_en
            FROM station s WHERE s.id = ?1
        """
        val found = database.first(sql, listOf(id), ::detail) ?: return null
        return found.copy(
            codes = codes(id),
            operators = operators(id),
            lines = lines(id),
            otherLines = otherLines(id),
            photos = photos("station", id),
        )
    }

    private fun detail(row: StationRow): StationDetail = StationDetail(
        summary = summary(row),
        prefecture = LocalizedText.either(row.optionalText(8), row.optionalText(9)),
        opened = row.optionalText(10),
        buildingYear = row.optionalInteger(11),
        about = LocalizedText.either(row.optionalText(12), row.optionalText(13)),
        codes = emptyList(),
        operators = emptyList(),
        lines = emptyList(),
        otherLines = emptyList(),
        photos = emptyList(),
    )

    fun family(id: String): List<String> =
        listOf(id) + database.rows("SELECT id FROM station WHERE parent_id = ?1 ORDER BY id", listOf(id)) { it.text(0) }

    fun codes(id: String): List<String> {
        val family = family(id)
        val marks = StationConnection.placeholders(family.size)
        return database.rows("SELECT station_numbers FROM station WHERE id IN ($marks)", family) { it.text(0) }
            .flatMap { it.split(" ") }
            .filter { it.isNotEmpty() }
            .distinct()
    }

    fun operators(id: String): List<StationOperator> {
        val family = family(id)
        val sql = """
            SELECT DISTINCT o.id, o.name_ja, o.name_en FROM station_operator so
            JOIN operator o ON o.id = so.operator_id
            WHERE so.station_id IN (${StationConnection.placeholders(family.size)}) ORDER BY o.rowid
        """
        return database.rows(sql, family) { row ->
            StationOperator(row.text(0), LocalizedText.of(row.text(1), row.optionalText(2)))
        }
    }

    fun lines(id: String): List<StationLine> {
        val family = family(id)
        val sql = """
            SELECT ${LineQueries.COLUMNS}, ls.station_code FROM ${LineQueries.TABLES}
            JOIN line_station ls ON ls.line_id = l.id
            WHERE ls.station_id IN (${StationConnection.placeholders(family.size)}) AND ls.covered_by IS NULL
            ORDER BY l.kind = 'shinkansen', l.name_kind = 'official', l.rowid
        """
        return database.rows(sql, family) { row -> StationLine(LineQueries.line(row), row.optionalText(11)) }
            .distinctBy { it.id }
    }

    fun otherLines(id: String): List<OtherLine> {
        val sql = """
            SELECT operator_name_ja, operator_name_en, line_name_ja, line_name_en
            FROM station_other_line WHERE station_id = ?1 ORDER BY rowid
        """
        return database.rows(sql, listOf(id)) { row ->
            LocalizedText.either(row.optionalText(2), row.optionalText(3))?.let { name ->
                OtherLine(LocalizedText.either(row.optionalText(0), row.optionalText(1)), name)
            }
        }.filterNotNull()
    }

    fun photos(owner: String, id: String): List<Photo> {
        val sql = """
            SELECT id, caption_ja, caption_en, url_960, url_1920, width, height, author, license, source_url
            FROM photo WHERE owner_type = ?1 AND owner_id = ?2 ORDER BY position
        """
        return database.rows(sql, listOf(owner, id)) { photo(it) }.filterNotNull()
    }

    fun nearest(to: Coordinate, limit: Int): List<NearbyStation> {
        var found = emptyList<NearbyStation>()
        for (span in spans) {
            found = around(to, span)
                .map { NearbyStation(it, to.meters(it.coordinate)) }
                .sortedBy { it.meters }
            val reach = to.reach(span)
            if (found.size >= limit && found.take(limit).all { it.meters <= reach }) break
        }
        return found.take(limit)
    }

    private fun around(center: Coordinate, span: Double): List<StationSummary> {
        val sql = """
            SELECT $COLUMNS FROM station s
            WHERE s.status = 'open' AND s.parent_id IS NULL
            AND s.lat BETWEEN ?1 AND ?2 AND s.lon BETWEEN ?3 AND ?4
        """
        val bounds = listOf(
            center.latitude - span,
            center.latitude + span,
            center.longitude - span,
            center.longitude + span,
        )
        return database.rows(sql, bounds) { summary(it) }
    }

    companion object {
        const val COLUMNS = "s.id, s.name_ja, s.name_en, s.name_kana, s.lat, s.lon, s.city_ja, s.city_en"
        private val spans = listOf(0.05, 0.25, 1.0, 5.0)

        fun summary(row: StationRow): StationSummary = StationSummary(
            id = row.text(0),
            name = LocalizedText.of(row.text(1), row.optionalText(2)),
            reading = row.optionalText(3),
            coordinate = Coordinate(row.real(4), row.real(5)),
            city = LocalizedText.either(row.optionalText(6), row.optionalText(7)),
        )

        fun photo(row: StationRow, first: Int = 0): Photo? {
            val id = row.optionalText(first) ?: return null
            val url = row.optionalText(first + 3)?.let(WebAddress::of) ?: return null
            return Photo(
                id = id,
                caption = LocalizedText.either(row.optionalText(first + 1), row.optionalText(first + 2)),
                url = url,
                largeUrl = row.optionalText(first + 4)?.let(WebAddress::of),
                width = row.integer(first + 5),
                height = row.integer(first + 6),
                author = row.text(first + 7),
                license = row.text(first + 8),
                sourceUrl = WebAddress.of(row.text(first + 9)),
            )
        }
    }
}

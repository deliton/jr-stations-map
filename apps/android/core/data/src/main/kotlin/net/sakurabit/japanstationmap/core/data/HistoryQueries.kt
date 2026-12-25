package net.sakurabit.japanstationmap.core.data

internal class HistoryQueries(private val database: StationConnection) {
    fun history(stationId: String): StationHistory = StationHistory(
        events = events("station", stationId),
        glossary = glossary(stationId),
        sources = sources("station", stationId),
        town = town(stationId),
        story = story(stationId),
    )

    private fun events(owner: String, id: String): List<HistoryEvent> {
        val sql = "SELECT year, body_ja, body_en, source_id FROM ${owner}_event WHERE ${owner}_id = ?1 ORDER BY seq"
        return database.rows(sql, listOf(id)) { row ->
            HistoryEvent(row.integer(0), LocalizedText.of(row.text(1), row.optionalText(2)), row.text(3))
        }
    }

    private fun glossary(stationId: String): List<GlossaryEntry> {
        val sql = """
            SELECT term_ja, term_en, term_reading, body_ja, body_en FROM station_glossary_term
            WHERE station_id = ?1 ORDER BY seq
        """
        return database.rows(sql, listOf(stationId)) { row ->
            GlossaryEntry(
                term = LocalizedText.of(row.text(0), row.optionalText(1)),
                reading = row.optionalText(2),
                explanation = LocalizedText.of(row.text(3), row.optionalText(4)),
            )
        }
    }

    private fun story(stationId: String): StationStory? {
        val columns = database.columns("story")
        val parts = listOf("title", "intro", "today").joinToString(", ") { part ->
            if ("${part}_ja" in columns) "${part}_ja, ${part}_en" else MISSING
        }
        return database.first("SELECT $parts FROM story WHERE id = ?1", listOf(stationId)) { row ->
            StationStory.of(
                title = LocalizedText.either(row.optionalText(0), row.optionalText(1)),
                intro = LocalizedText.either(row.optionalText(2), row.optionalText(3)),
                today = LocalizedText.either(row.optionalText(4), row.optionalText(5)),
            )
        }
    }

    private fun highlights(townId: String): List<TownHighlight> {
        val title = if ("title_ja" in database.columns("town_highlight")) "title_ja, title_en" else MISSING
        val sql = "SELECT body_ja, body_en, source_id, $title FROM town_highlight WHERE town_id = ?1 ORDER BY seq"
        return database.rows(sql, listOf(townId)) { row ->
            TownHighlight(
                title = LocalizedText.either(row.optionalText(3), row.optionalText(4)),
                text = LocalizedText.of(row.text(0), row.optionalText(1)),
                sourceId = row.text(2),
            )
        }
    }

    private fun town(stationId: String): TownHistory? {
        val sql = """
            SELECT t.id, t.name_ja, t.name_en FROM station_town st JOIN town t ON t.id = st.town_id
            WHERE st.station_id = ?1
        """
        val (id, name) = database.first(sql, listOf(stationId)) { row ->
            row.text(0) to LocalizedText.of(row.text(1), row.optionalText(2))
        } ?: return null
        return TownHistory(id, name, events("town", id), highlights(id), sources("town", id))
    }

    fun sources(owner: String, id: String): List<TextSource> {
        val sql = """
            SELECT ts.source_id, ts.title, ts.url, ts.history_url, ts.license, ts.license_url, n.body_ja, n.body_en
            FROM text_source ts JOIN text_notice n ON n.id = ts.notice_id
            WHERE ts.owner_type = ?1 AND ts.owner_id = ?2 ORDER BY ts.source_id
        """
        return database.rows(sql, listOf(owner, id)) { row ->
            TextSource(
                id = row.text(0),
                title = row.text(1),
                url = WebAddress.of(row.text(2)),
                historyUrl = WebAddress.of(row.text(3)),
                license = row.text(4),
                licenseUrl = WebAddress.of(row.text(5)),
                notice = LocalizedText.of(row.text(6), row.optionalText(7)),
            )
        }
    }

    private companion object {
        const val MISSING = "NULL, NULL"
    }
}

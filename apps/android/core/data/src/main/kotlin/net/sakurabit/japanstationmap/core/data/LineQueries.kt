package net.sakurabit.japanstationmap.core.data

import kotlin.math.max

internal class NetworkShape(val line: String, val points: List<Coordinate>, val area: TraceArea)

internal class LineQueries(private val database: StationConnection, private val cache: LibraryCache) {
    fun profile(id: String): LineProfile? {
        val sql = "SELECT $COLUMNS, l.symbol, l.name_kind FROM $TABLES WHERE l.id = ?1"
        val found = database.first(sql, listOf(id)) { row ->
            LineProfile(
                line = line(row),
                stops = emptyList(),
                symbol = row.optionalText(11),
                isPopularName = row.text(12) == "popular",
            )
        } ?: return null
        val stops = stops(id)
        val profile = found.copy(
            stops = stops,
            sections = sections(id),
            covering = lines(coveringIds(stops)),
            branchNames = branchNames(stops),
            shape = shape(id),
        )
        val trace = trace(profile)
        return profile.copy(trace = trace.copy(nearby = network(trace, besides = id)))
    }

    private fun stops(id: String): List<LineStop> {
        val sql = """
            SELECT ${StationQueries.COLUMNS}, ls.seq, ls.station_code, ls.branch, ls.covered_by,
            b.from_station_id, b.to_station_id FROM line_station ls JOIN station s ON s.id = ls.station_id
            LEFT JOIN line_branch b ON b.line_id = ls.line_id AND b.id = ls.branch
            WHERE ls.line_id = ?1 ORDER BY ls.seq, s.id
        """
        return database.rows(sql, listOf(id)) { row ->
            LineStop(
                station = StationQueries.summary(row),
                sequence = row.integer(8),
                code = row.optionalText(9),
                branch = row.optionalText(10),
                coveredBy = row.optionalText(11),
                junction = row.optionalText(12),
                rejoins = row.optionalText(13),
            )
        }
    }

    fun lines(ids: List<String>): List<LineSummary> {
        if (ids.isEmpty()) return emptyList()
        val sql = "SELECT $COLUMNS FROM $TABLES WHERE l.id IN (${StationConnection.placeholders(ids.size)})"
        val found = database.rows(sql, ids) { line(it) }.associateBy { it.id }
        return ids.mapNotNull(found::get)
    }

    private fun sections(id: String): List<LineSection> {
        val sql = """
            SELECT sec.seq, f.name_ja, f.name_en, t.name_ja, t.name_en, $COLUMNS
            FROM line_section sec JOIN line l ON l.id = sec.official_line_id JOIN operator o ON o.id = l.operator_id
            JOIN station f ON f.id = sec.from_station_id JOIN station t ON t.id = sec.to_station_id
            WHERE sec.line_id = ?1 ORDER BY sec.seq
        """
        return database.rows(sql, listOf(id)) { row ->
            LineSection(
                sequence = row.integer(0),
                line = line(row, first = 5),
                start = LocalizedText.of(row.text(1), row.optionalText(2)),
                end = LocalizedText.of(row.text(3), row.optionalText(4)),
            )
        }
    }

    fun branchNames(stops: List<LineStop>): Map<String, LocalizedText> {
        val junctions = stops.filter { it.branch?.startsWith("part-") == false }
            .associate { it.branch.orEmpty() to it.leaves.orEmpty() }
        val ids = junctions.values.distinct().sorted()
        if (ids.isEmpty()) return emptyMap()
        val sql = "SELECT id, name_ja, name_en FROM station WHERE id IN (${StationConnection.placeholders(ids.size)})"
        val names = database.rows(sql, ids) { row ->
            row.text(0) to LocalizedText.of(row.text(1), row.optionalText(2))
        }.toMap()
        return buildMap {
            for ((branch, junction) in junctions) names[junction]?.let { put(branch, it) }
        }
    }

    private fun shape(id: String): List<String> {
        val sql = "SELECT polyline FROM line_shape WHERE line_id = ?1 ORDER BY zoom = ?2 DESC, zoom DESC LIMIT 1"
        return database.rows(sql, listOf(id, TRACE_ZOOM)) { it.text(0) }.flatMap(::pieces)
    }

    private fun trace(profile: LineProfile): LineTrace =
        LineTrace.plan(profile, TraceGeometry.pieces(profile.shape)) { start, end ->
            sharingLines(start.id, end.id, besides = profile.line.id)
                .flatMap { TraceGeometry.pieces(shape(it)) }
        }

    fun network(trace: LineTrace, besides: String): List<List<Coordinate>> {
        val area = trace.area ?: return emptyList()
        val visible = TraceFrame(area, WIDEST_CARD).visible.grown(CARD_MARGIN)
        val zoom = if (max(area.spanX, area.spanY) > OVERVIEW_SPAN) 0 else TRACE_ZOOM
        return shapes(zoom).filter { it.line != besides && it.area.meets(visible) }.map { it.points }
    }

    fun shapes(zoom: Int): List<NetworkShape> = cache.value(LibraryKey.Network(zoom)) {
        val sql = "SELECT line_id, polyline FROM line_shape WHERE zoom = ?1 ORDER BY line_id"
        database.rows(sql, listOf(zoom)) { it.text(0) to it.text(1) }.flatMap { (line, encoded) ->
            TraceGeometry.pieces(pieces(encoded)).mapNotNull { points ->
                TraceArea.of(points)?.let { NetworkShape(line, points, it) }
            }
        }
    }

    private fun sharingLines(first: String, second: String, besides: String): List<String> {
        val sql = """
            SELECT DISTINCT x.line_id FROM line_station x JOIN station sx ON sx.id = x.station_id
            JOIN line_station y ON y.line_id = x.line_id JOIN station sy ON sy.id = y.station_id
            WHERE COALESCE(sx.parent_id, sx.id) = (SELECT COALESCE(parent_id, id) FROM station WHERE id = ?1)
            AND COALESCE(sy.parent_id, sy.id) = (SELECT COALESCE(parent_id, id) FROM station WHERE id = ?2)
            AND x.line_id <> ?3 ORDER BY x.line_id
        """
        return database.rows(sql, listOf(first, second, besides)) { it.text(0) }
    }

    fun serving(stationIds: List<String>): Map<String, List<LineSummary>> {
        if (stationIds.isEmpty()) return emptyMap()
        val sql = """
            SELECT $COLUMNS, COALESCE(st.parent_id, st.id) FROM $TABLES
            JOIN line_station ls ON ls.line_id = l.id JOIN station st ON st.id = ls.station_id
            WHERE COALESCE(st.parent_id, st.id) IN (${StationConnection.placeholders(stationIds.size)})
                AND ls.covered_by IS NULL
            ORDER BY l.kind = 'shinkansen', l.name_kind = 'official', l.rowid
        """
        return database.rows(sql, stationIds) { it.text(11) to line(it) }
            .groupBy({ it.first }, { it.second })
            .mapValues { (_, lines) -> lines.distinctBy { it.id } }
    }

    companion object {
        const val COLUMNS = "l.id, l.name_ja, l.name_en, l.color, l.kind, o.name_ja, o.name_en, " +
            "l.toward_start_ja, l.toward_start_en, l.toward_end_ja, l.toward_end_en"
        const val TABLES = "line l JOIN operator o ON o.id = l.operator_id"
        const val TRACE_ZOOM = 10
        const val OVERVIEW_SPAN = 2.0
        const val WIDEST_CARD = 408.0
        const val CARD_MARGIN = 0.25

        fun line(row: StationRow, first: Int = 0): LineSummary = LineSummary(
            id = row.text(first),
            name = LocalizedText.of(row.text(first + 1), row.optionalText(first + 2)),
            colorHex = row.optionalText(first + 3),
            kind = LineKind.of(row.text(first + 4)),
            operatorName = LocalizedText.of(row.text(first + 5), row.optionalText(first + 6)),
            towardStart = LocalizedText.either(row.optionalText(first + 7), row.optionalText(first + 8)),
            towardEnd = LocalizedText.either(row.optionalText(first + 9), row.optionalText(first + 10)),
        )

        fun coveringIds(stops: List<LineStop>): List<String> = stops.mapNotNull { it.coveredBy }.distinct()

        private fun pieces(encoded: String): List<String> = encoded.split(" ").filter { it.isNotEmpty() }
    }
}

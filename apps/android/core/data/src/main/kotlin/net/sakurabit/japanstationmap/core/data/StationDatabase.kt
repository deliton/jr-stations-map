package net.sakurabit.japanstationmap.core.data

import java.io.File
import kotlinx.coroutines.CoroutineDispatcher
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext

interface StationMapStore {
    suspend fun stations(language: StationLanguage): List<StationRecord>

    suspend fun linePaths(
        detail: LineDetail,
        area: StationArea,
        known: Map<String, LinePath> = emptyMap(),
    ): List<LinePath>
}

class StationDatabase(file: File, private val dispatcher: CoroutineDispatcher = Dispatchers.IO) :
    StationMapStore,
    AutoCloseable {
    private val mutex = Mutex()
    private val connection = StationConnection(file)

    override suspend fun stations(language: StationLanguage): List<StationRecord> = reading {
        val title = when (language) {
            StationLanguage.Japanese -> "COALESCE(name_ja, name_en, id)"
            StationLanguage.English -> "COALESCE(name_en, name_ja, id)"
        }
        spread(connection.rows(stationsSql(title), row = ::record))
    }

    override suspend fun linePaths(
        detail: LineDetail,
        area: StationArea,
        known: Map<String, LinePath>,
    ): List<LinePath> = reading {
        val bounds = listOf(detail.level, area.north, area.south, area.east, area.west)
        connection.rows(LINES, bounds) { row -> known[row.text(0)] ?: path(row) }
    }

    override fun close() = connection.close()

    private suspend fun <Value> reading(read: () -> Value): Value =
        mutex.withLock { withContext(dispatcher) { read() } }

    private fun record(row: StationRow): StationRecord = StationRecord(
        id = row.text(0),
        title = row.text(1),
        place = Coordinate(row.real(2), row.real(3)),
        lineColors = row.text(4).split(",").filter { it.isNotEmpty() }.sorted(),
        lineCount = row.integer(5),
        link = EncodedPolyline.decode(row.text(6)),
        isShinkansenStop = row.integer(7) == 1,
    )

    private fun path(row: StationRow): LinePath = LinePath(
        id = row.text(0),
        lineId = row.text(1),
        colorHex = row.optionalText(2),
        coordinates = EncodedPolyline.decode(row.text(3)),
        lanes = LaneMark.parse(row.optionalText(4)),
        kind = LineKind.of(row.text(5)),
    )

    private fun spread(ranked: List<StationRecord>): List<StationRecord> {
        val clearances = StationDensity.clearances(ranked.map { it.place })
        val stops = ranked.filter { it.isShinkansenStop }
        val tags = stops.map { it.id }.zip(StationDensity.clearances(stops.map { it.place })).toMap()
        return ranked.zip(clearances) { station, clearance ->
            station.copy(clearance = clearance, tagClearance = tags[station.id] ?: 0.0)
        }
    }

    private companion object {
        const val LINES = """
            SELECT track.id, line.id, line.color, track.polyline, track.lanes, line.kind
            FROM line_track track JOIN line ON line.id = track.line_id
            WHERE track.level = ?1 AND track.south <= ?2 AND track.north >= ?3 AND track.west <= ?4 AND track.east >= ?5
            ORDER BY line.name_kind, line.id, track.id
        """

        fun stationsSql(title: String): String = """
            WITH served AS (
                SELECT line_station.station_id AS station,
                MAX(COUNT(DISTINCT line.name_ja), COUNT(DISTINCT line.color)) AS lines,
                GROUP_CONCAT(DISTINCT line.color) AS colors,
                MAX(line.kind = 'shinkansen') AS express
                FROM line_station JOIN line ON line.id = line_station.line_id
                WHERE line_station.covered_by IS NULL OR line_station.covered_by = line_station.line_id
                GROUP BY line_station.station_id
            ), shared AS (
                SELECT station_id AS station, COUNT(*) AS others FROM station_other_line GROUP BY station_id
            )
            SELECT id, $title, IFNULL(pin.lat, station.lat), IFNULL(pin.lon, station.lon),
            served.colors, IFNULL(served.lines, 0), pin.link, IFNULL(served.express, 0)
            FROM station LEFT JOIN served ON served.station = id LEFT JOIN shared ON shared.station = id
            LEFT JOIN station_pin pin ON pin.station_id = id
            WHERE status = 'open' AND parent_id IS NULL
            ORDER BY 6 DESC, IFNULL(shared.others, 0) DESC, id
        """
    }
}

package net.sakurabit.japanstationmap.core.data

import java.io.File
import kotlinx.coroutines.runBlocking

object Bundled {
    const val KYOTO = "Q801046"
    const val NARA_LINE = "Q1157044-jr-west"

    val file = File(checkNotNull(System.getProperty("stations.database")) { "stations.database is not set" })

    val library: StationLibrary by lazy { StationLibrary(file) }

    val map: StationDatabase by lazy { StationDatabase(file) }

    internal val connection: StationConnection by lazy { StationConnection(file) }

    val ranked: List<StationRecord> by lazy { runBlocking { map.stations(StationLanguage.Japanese) } }

    fun ids(sql: String): List<String> = connection.rows(sql) { it.text(0) }
}

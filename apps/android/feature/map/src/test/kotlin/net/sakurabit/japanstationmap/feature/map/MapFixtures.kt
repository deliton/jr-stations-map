package net.sakurabit.japanstationmap.feature.map

import kotlinx.coroutines.Dispatchers
import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.LineDetail
import net.sakurabit.japanstationmap.core.data.LinePath
import net.sakurabit.japanstationmap.core.data.LocalizedText
import net.sakurabit.japanstationmap.core.data.MapPlaceRecord
import net.sakurabit.japanstationmap.core.data.MapRegion
import net.sakurabit.japanstationmap.core.data.StationArea
import net.sakurabit.japanstationmap.core.data.StationDatabase
import net.sakurabit.japanstationmap.core.data.StationDatabaseException
import net.sakurabit.japanstationmap.core.data.StationLanguage
import net.sakurabit.japanstationmap.core.data.StationLibrary
import net.sakurabit.japanstationmap.core.data.StationMapStore
import net.sakurabit.japanstationmap.core.data.StationRecord
import net.sakurabit.japanstationmap.core.design.RailLine
import org.junit.Assert.assertEquals
import java.io.File

object MapFixtures {
    const val KYOTO = "Q801046"
    const val SHIMBASHI = "Q801436"
    const val YURAKUCHO = "Q801655"
    const val TOKYO = "Q283196"
    val kyotoCentre = Coordinate(34.9858, 135.7588)
    val tokyoCentre = Coordinate(35.6812, 139.7671)
    val japan = MapRegion(Coordinate(36.5, 137.5), 22.0, 22.0)
    val file = File(System.getProperty("stations.database"))
    val library = StationLibrary(file)
    val database = StationDatabase(file)
    val kyotoName = LocalizedText("京都", "Kyōto")

    fun model() = StationMapModel(database, StationLanguage.Japanese, Dispatchers.Default)

    fun region(span: Double) = MapRegion(kyotoCentre, span, span)

    fun hub(
        id: String = KYOTO,
        at: Coordinate = Coordinate(34.985458, 135.757755),
        lines: List<RailLine> = emptyList(),
    ) = SelectedStation(id, kyotoName, at, lines)

    fun place(
        id: String,
        category: String,
        at: Coordinate,
    ) = MapPlaceRecord(id, category, LocalizedText(id, id), at, isLandmark = false, walkMinutes = 5)
}

object BrokenMapStore : StationMapStore {
    override suspend fun stations(language: StationLanguage): List<StationRecord> =
        throw StationDatabaseException.Query("broken")

    override suspend fun linePaths(
        detail: LineDetail,
        area: StationArea,
        known: Map<String, LinePath>,
    ): List<LinePath> = throw StationDatabaseException.Query("broken")
}

fun assertNear(
    expected: Double,
    actual: Double,
    slack: Double = 0.01,
) = assertEquals(expected, actual, slack)

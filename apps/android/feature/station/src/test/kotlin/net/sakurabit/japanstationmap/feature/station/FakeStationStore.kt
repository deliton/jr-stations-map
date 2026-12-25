package net.sakurabit.japanstationmap.feature.station

import java.io.IOException
import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.EmptyStore
import net.sakurabit.japanstationmap.core.data.LineProfile
import net.sakurabit.japanstationmap.core.data.NearbyStation
import net.sakurabit.japanstationmap.core.data.StationDetail
import net.sakurabit.japanstationmap.core.data.StationHistory
import net.sakurabit.japanstationmap.core.data.StationSample
import net.sakurabit.japanstationmap.core.data.StationStore

class FakeStationStore(
    private val detail: StationDetail? = StationSample.kyoto,
    private val profiles: List<LineProfile> = StationSample.profiles.take(1),
    private val fails: Boolean = false
) : StationStore by EmptyStore() {
    val asked = mutableListOf<String>()

    override suspend fun station(id: String): StationDetail? {
        asked.add(id)
        if (fails) throw IOException("The store does not open")
        return detail
    }

    override suspend fun history(stationId: String) =
        StationHistory(emptyList(), emptyList(), emptyList(), town = StationSample.town)

    override suspend fun line(id: String): LineProfile? = profiles.firstOrNull { it.line.id == id }

    override suspend fun nearestStations(to: Coordinate, limit: Int): List<NearbyStation> =
        listOfNotNull(detail).map { NearbyStation(it.summary, meters = 0.0) }.take(limit)
}

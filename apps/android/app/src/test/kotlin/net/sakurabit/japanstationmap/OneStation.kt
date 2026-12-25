package net.sakurabit.japanstationmap

import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.EmptyStore
import net.sakurabit.japanstationmap.core.data.NearbyStation
import net.sakurabit.japanstationmap.core.data.StationDetail
import net.sakurabit.japanstationmap.core.data.StationSample
import net.sakurabit.japanstationmap.core.data.StationStore

class OneStation(private val rest: StationStore = EmptyStore()) : StationStore by rest {
    override suspend fun station(id: String): StationDetail? = StationSample.kyoto.takeIf { it.summary.id == id }

    override suspend fun nearestStations(to: Coordinate, limit: Int) =
        listOf(NearbyStation(StationSample.kyotoSummary, meters = 0.0))
}

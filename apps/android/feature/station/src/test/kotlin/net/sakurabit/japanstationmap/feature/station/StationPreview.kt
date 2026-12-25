package net.sakurabit.japanstationmap.feature.station

import net.sakurabit.japanstationmap.core.data.HistorySample
import net.sakurabit.japanstationmap.core.data.StationSample
import net.sakurabit.japanstationmap.core.data.TownFact

object StationPreview {
    val lines: List<StationLineItem> =
        StationSample.profiles.mapNotNull { StationLineItem.of(it, StationSample.kyotoSummary.id) }

    val content = StationContent(
        detail = StationSample.kyoto,
        lines = lines,
        fact = TownFact.of(StationSample.town),
        history = HistorySample.kyoto,
        places = emptyList(),
    )
}

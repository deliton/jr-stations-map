package net.sakurabit.japanstationmap.feature.map

import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.LocalizedText
import net.sakurabit.japanstationmap.core.data.StationDetail
import net.sakurabit.japanstationmap.core.design.RailLine
import net.sakurabit.japanstationmap.core.design.SearchMeta
import net.sakurabit.japanstationmap.core.design.StationHubLabel
import net.sakurabit.japanstationmap.core.design.TagSide

data class SelectedStation(
    val id: String,
    val name: LocalizedText,
    val coordinate: Coordinate,
    val lines: List<RailLine>,
) {
    val isShinkansenStop: Boolean get() = lines.any { it.isShinkansen }

    fun hub(stationId: String): SelectedStation? = takeIf { id == stationId }

    companion object {
        fun of(detail: StationDetail) =
            SelectedStation(
                id = detail.id,
                name = detail.summary.name.withoutStation,
                coordinate = detail.summary.coordinate,
                lines = SearchMeta.chips(detail.lines.map { it.line }),
            )
    }
}

object HubBox {
    const val LIFT = 33.0
    const val POINTER_WIDTH = 14.0
    const val POINTER_HEIGHT = 9.0
    const val LABEL_TOP = 28.0
    const val LABEL_HEIGHT = 20.0
    const val TOP = LIFT + MapSize.HUB / 2 + 3
    const val HEIGHT = 2 * (TOP + LABEL_HEIGHT)
    val tagRise: Double = -TagLayout.box(isHub = true, dot = 0.0, side = TagSide.Right).top + 2 - TOP

    fun label(
        station: SelectedStation,
        above: Boolean,
    ): PlaneBox {
        val box = label(StationHubLabel.width(station.name), above)
        return if (above && station.isShinkansenStop) box.copy(top = box.top - tagRise) else box
    }

    fun label(
        width: Double = MapPinLayout.NAME_WIDTH,
        above: Boolean,
    ) = PlaneBox(-width / 2, if (above) -TOP - LABEL_HEIGHT else LABEL_TOP, width, LABEL_HEIGHT)
}

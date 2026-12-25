package net.sakurabit.japanstationmap.feature.map

import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.MapPlaceRecord
import net.sakurabit.japanstationmap.core.data.PlanePoint
import net.sakurabit.japanstationmap.core.data.PlaneSize
import net.sakurabit.japanstationmap.core.design.CalloutPlacement
import kotlin.math.max
import kotlin.math.min

data class MapPinLayout(
    val stations: List<PlanePoint>,
    val hub: PlanePoint? = null,
    val labelIsAbove: Boolean = false,
    val raisedLabel: PlaneBox? = null,
    val tagSides: List<PlaneBox> = emptyList(),
) {
    fun fitting(
        places: List<MapPlaceRecord>,
        project: (Coordinate) -> PlanePoint?,
    ): List<MapPlaceRecord> {
        val taken = (stations.flatMap(::takenBy) + takenByHub() + listOfNotNull(raisedLabel)).toMutableList()
        var sides = tagSides
        val chosen = mutableListOf<MapPlaceRecord>()
        for (place in places) {
            if (chosen.size == LIMIT) break
            val box = project(place.coordinate)?.let(::box) ?: continue
            val freeSides = sides.filterNot(box::meets)
            if (taken.none(box::meets) && (sides.isEmpty() || freeSides.isNotEmpty())) {
                sides = freeSides
                taken += box
                chosen += place
            }
        }
        return chosen
    }

    private fun takenByHub(): List<PlaneBox> {
        val hub = hub ?: return emptyList()
        return listOf(
            PlaneBox(hub.x - HUB_REACH, hub.y - HubBox.TOP, 2 * HUB_REACH, HubBox.TOP),
            HubBox.label(above = labelIsAbove).moved(hub),
        )
    }

    companion object {
        const val PIN_WIDTH = MapSize.HIT
        const val PIN_HEIGHT = 46.0
        const val DOT_REACH = MapSize.STATION_DOT / 2 + 2
        const val HUB_REACH = MapSize.HUB / 2 + 3
        const val NAME_WIDTH = 90.0
        const val NAME_HEIGHT = 12.0
        const val LIMIT = 24

        fun box(tip: PlanePoint) = PlaneBox(tip.x - PIN_WIDTH / 2, tip.y - PIN_HEIGHT, PIN_WIDTH, PIN_HEIGHT)

        fun takenBy(station: PlanePoint): List<PlaneBox> =
            listOf(
                PlaneBox(station.x - DOT_REACH, station.y - DOT_REACH, 2 * DOT_REACH, 2 * DOT_REACH),
                PlaneBox(station.x - NAME_WIDTH / 2, station.y + MapSize.HIT / 2, NAME_WIDTH, NAME_HEIGHT),
            )

        fun <Item> alternating(
            first: List<Item>,
            second: List<Item>,
        ): List<Item> {
            val shared = min(first.size, second.size)
            return first.zip(second).flatMap { it.toList() } + first.drop(shared) + second.drop(shared)
        }
    }
}

data class CalloutSpot(
    val edge: PlanePoint,
    val tailOffset: Double,
    val placement: CalloutPlacement,
) {
    companion object {
        const val WIDTH = 236.0
        const val MARGIN = 12.0
        const val TAIL_INSET = 24.0
        const val ROOM_ABOVE = 150.0
        const val GAP = 4.0

        fun at(
            tip: PlanePoint,
            size: PlaneSize,
        ): CalloutSpot? {
            if (!PlaneBox(0.0, 0.0, size.width, size.height).holds(tip)) return null
            val half = WIDTH / 2
            val furthest = max(half + MARGIN, size.width - half - MARGIN)
            val middle = clamped(tip.x, half + MARGIN, furthest)
            val reach = half - TAIL_INSET
            val isAbove = tip.y > ROOM_ABOVE
            val height = if (isAbove) tip.y - MapPinLayout.PIN_HEIGHT - GAP else tip.y + GAP
            return CalloutSpot(
                edge = PlanePoint(middle, height),
                tailOffset = clamped(tip.x - middle, -reach, reach),
                placement = if (isAbove) CalloutPlacement.AbovePin else CalloutPlacement.BelowPin,
            )
        }
    }
}

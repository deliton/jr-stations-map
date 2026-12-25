package net.sakurabit.japanstationmap.feature.map

import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.MapPlaceRecord
import net.sakurabit.japanstationmap.core.data.PlanePoint
import net.sakurabit.japanstationmap.core.data.StationDensity
import net.sakurabit.japanstationmap.core.data.StationRecord
import net.sakurabit.japanstationmap.core.design.ShinkansenTag
import net.sakurabit.japanstationmap.core.design.TagSide

data class HubSpace(
    val raisedLabel: MapCover? = null,
    val tagSides: List<MapCover> = emptyList(),
)

data class MapMarks(
    val stations: List<StationRecord>,
    val selected: SelectedStation?,
    val tagged: Map<String, TagSide>,
    val dot: Double,
    val labelIsAbove: Boolean = false,
    val places: List<MapPlaceRecord> = emptyList(),
    val user: Coordinate? = null,
) {
    val hub: StationRecord? get() = stations.firstOrNull { it.id == selected?.id }

    val tags: List<MapCover>
        get() = stations.mapNotNull { station -> tagged[station.id]?.let { tag(station, it) } }

    val hubSpace: HubSpace
        get() =
            HubSpace(
                raisedLabel = if (labelIsAbove) hub?.let(::label) else null,
                tagSides = hub?.takeIf { it.isShinkansenStop }?.let(::bothTags).orEmpty(),
            )

    val covers: List<MapCover>
        get() {
            val pins = places.map { MapCover(it.coordinate, PIN_HEAD, PIN_CORNER) }
            val person = listOfNotNull(user?.let { MapCover.circle(it, USER_RADIUS) })
            return stations.flatMap(::marks) + tags + pins + person
        }

    private fun bothTags(station: StationRecord): List<MapCover> = TagSide.entries.map { tag(station, it) }

    private fun tag(
        station: StationRecord,
        side: TagSide,
    ) = MapCover(station.place, TagLayout.box(selected?.id == station.id, dot, side), TAG_CORNER)

    private fun label(station: StationRecord): MapCover? =
        selected?.let { MapCover(station.place, HubBox.label(it, labelIsAbove), LABEL_CORNER) }

    private fun marks(station: StationRecord): List<MapCover> {
        if (station.id != selected?.id) return listOf(MapCover.circle(station.place, dot / 2))
        val hub = MapCover.circle(station.place, MapSize.HUB / 2, HubBox.LIFT)
        return listOfNotNull(hub, label(station))
    }

    companion object {
        const val USER_RADIUS = 14.0
        private const val PIN_CORNER = 15.0
        private const val TAG_CORNER = 11.0
        private const val LABEL_CORNER = 6.0
        val PIN_HEAD = PlaneBox(-19.0, -MapPinLayout.PIN_HEIGHT, 38.0, MapPinLayout.PIN_HEIGHT)
    }
}

data class TagLayout(
    val scale: Double,
    val heading: Double,
    val hubId: String?,
    val dot: Double,
    val places: List<Coordinate>,
) {
    fun sides(stops: List<StationRecord>): Map<String, TagSide> {
        val taken = places.map { MapMarks.PIN_HEAD.moved(spot(it)) }.toMutableList()
        val sides = mutableMapOf<String, TagSide>()
        for (stop in stops) {
            val middle = spot(stop.place)
            val free =
                TagSide.entries
                    .map { side -> side to box(stop.id == hubId, dot, side).moved(middle) }
                    .firstOrNull { (_, box) -> taken.none(box::meets) }
            if (free != null) {
                taken += free.second
                sides[stop.id] = free.first
            }
        }
        return sides
    }

    fun spot(place: Coordinate): PlanePoint = StationDensity.turned(StationDensity.position(place) * scale, heading)

    companion object {
        fun box(
            isHub: Boolean,
            dot: Double,
            side: TagSide,
        ): PlaneBox {
            val radius = if (isHub) MapSize.HUB / 2 else dot / 2
            val lift = if (isHub) HubBox.LIFT else 0.0
            val corner = ShinkansenTag.corner(radius)
            val left = if (side == TagSide.Right) corner.x else -corner.x - ShinkansenTag.WIDTH
            return PlaneBox(left, corner.y - ShinkansenTag.HEIGHT - lift, ShinkansenTag.WIDTH, ShinkansenTag.HEIGHT)
        }
    }
}

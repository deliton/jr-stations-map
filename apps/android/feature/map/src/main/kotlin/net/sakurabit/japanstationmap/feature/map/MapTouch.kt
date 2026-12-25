package net.sakurabit.japanstationmap.feature.map

import net.sakurabit.japanstationmap.core.data.PlanePoint

sealed interface MapTarget {
    data class Station(
        val id: String,
    ) : MapTarget

    data class Place(
        val id: String,
    ) : MapTarget
}

object MapTouch {
    fun target(
        scene: MapScene,
        point: PlanePoint,
    ): MapTarget? = underPerson(scene, point) ?: place(scene, point) ?: station(scene, point)

    private fun underPerson(
        scene: MapScene,
        point: PlanePoint,
    ): MapTarget? {
        val fix = scene.location?.fix?.takeIf { it.isExact } ?: return null
        val offset = point - (scene.project(fix.coordinate) ?: return null)
        if (!square(MapSize.ICON).holds(offset) || !scene.showsStations) return null
        return scene.map.station(offset, fix.coordinate, scene.kept)?.let { MapTarget.Station(it.id) }
    }

    private fun place(
        scene: MapScene,
        point: PlanePoint,
    ): MapTarget? =
        scene.places.pins
            .mapNotNull { pin -> scene.project(pin.coordinate)?.let { pin to it } }
            .filter { (_, tip) -> MapPinLayout.box(tip).holds(point) }
            .maxByOrNull { (_, tip) -> tip.y }
            ?.let { (pin, _) -> MapTarget.Place(pin.id) }

    private fun station(
        scene: MapScene,
        point: PlanePoint,
    ): MapTarget? {
        val marks = scene.marks
        val hit =
            marks.stations
                .mapNotNull { station -> scene.project(station.place)?.let { station to point - it } }
                .filter { (station, offset) -> frame(station.id == marks.selected?.id).holds(offset) }
                .minByOrNull { (_, offset) -> offset.length } ?: return null
        val nearest = scene.map.station(hit.second, hit.first.place, scene.kept)
        return MapTarget.Station(nearest?.id ?: hit.first.id)
    }

    private fun frame(isHub: Boolean): PlaneBox =
        if (isHub) PlaneBox(-MapSize.HUB / 2, -HubBox.HEIGHT / 2, MapSize.HUB, HubBox.HEIGHT) else square(MapSize.HIT)

    private fun square(side: Double) = PlaneBox(-side / 2, -side / 2, side, side)
}

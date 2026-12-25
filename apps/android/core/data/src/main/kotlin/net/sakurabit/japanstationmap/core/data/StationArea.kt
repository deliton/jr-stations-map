package net.sakurabit.japanstationmap.core.data

data class MapRegion(val center: Coordinate, val latitudeSpan: Double, val longitudeSpan: Double)

data class StationArea(val south: Double, val north: Double, val west: Double, val east: Double) {
    constructor(region: MapRegion) : this(
        south = region.center.latitude - region.latitudeSpan / 2,
        north = region.center.latitude + region.latitudeSpan / 2,
        west = region.center.longitude - region.longitudeSpan / 2,
        east = region.center.longitude + region.longitudeSpan / 2,
    )

    fun widened(by: Double): StationArea {
        val height = (north - south) * by
        val width = (east - west) * by
        return StationArea(south - height, north + height, west - width, east + width)
    }

    operator fun contains(point: Coordinate): Boolean =
        point.latitude in south..north && point.longitude in west..east
}

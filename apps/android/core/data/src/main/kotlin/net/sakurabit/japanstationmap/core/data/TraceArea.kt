package net.sakurabit.japanstationmap.core.data

import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.min

data class TraceArea(val south: Double, val north: Double, val west: Double, val east: Double) {
    val center: Coordinate get() = Coordinate((south + north) / 2, (west + east) / 2)

    val widthScale: Double get() = cos(center.latitude * PI / 180)

    val spanX: Double get() = max((east - west) * widthScale, SMALLEST_SPAN)

    val spanY: Double get() = max(north - south, SMALLEST_SPAN)

    fun grown(by: Double): TraceArea {
        val latitude = (north - south) * by
        val longitude = (east - west) * by
        return TraceArea(south - latitude, north + latitude, west - longitude, east + longitude)
    }

    fun meets(other: TraceArea): Boolean =
        south <= other.north && north >= other.south && west <= other.east && east >= other.west

    companion object {
        private const val SMALLEST_SPAN = 1e-6

        fun of(points: List<Coordinate>): TraceArea? =
            if (points.isEmpty()) {
                null
            } else {
                TraceArea(
                    south = points.minOf { it.latitude },
                    north = points.maxOf { it.latitude },
                    west = points.minOf { it.longitude },
                    east = points.maxOf { it.longitude },
                )
            }
    }
}

data class TraceFrame(val area: TraceArea, val size: PlaneSize) {
    constructor(area: TraceArea, width: Double) : this(area, PlaneSize(width, fittedHeight(area, width)))

    val scale: Double
        get() = min(
            max(size.width - INSET * 2, 1.0) / area.spanX,
            (size.height - INSET * 2) / area.spanY,
        )

    val visible: TraceArea
        get() {
            val latitude = size.height / 2 / scale
            val longitude = size.width / 2 / scale / area.widthScale
            val center = area.center
            return TraceArea(
                south = center.latitude - latitude,
                north = center.latitude + latitude,
                west = center.longitude - longitude,
                east = center.longitude + longitude,
            )
        }

    fun point(coordinate: Coordinate): PlanePoint {
        val center = area.center
        return PlanePoint(
            x = size.width / 2 + (coordinate.longitude - center.longitude) * area.widthScale * scale,
            y = size.height / 2 - (coordinate.latitude - center.latitude) * scale,
        )
    }

    companion object {
        const val INSET = 30.0
        val heights = 170.0..280.0

        private fun fittedHeight(area: TraceArea, width: Double): Double {
            val drawn = max(width - INSET * 2, 1.0)
            return (drawn * area.spanY / area.spanX + INSET * 2).coerceIn(heights)
        }
    }
}

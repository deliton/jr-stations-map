package net.sakurabit.japanstationmap.feature.places

import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.MapScale
import net.sakurabit.japanstationmap.core.data.PlanePoint
import net.sakurabit.japanstationmap.core.data.PlaneSize
import net.sakurabit.japanstationmap.core.data.PlaceSummary
import net.sakurabit.japanstationmap.core.design.Size
import net.sakurabit.japanstationmap.core.design.Space

data class PlaneBox(val left: Double, val top: Double, val right: Double, val bottom: Double) {
    fun intersects(other: PlaneBox): Boolean =
        left < other.right && other.left < right && top < other.bottom && other.top < bottom

    operator fun contains(other: PlaneBox): Boolean =
        other.left >= left && other.right <= right && other.top >= top && other.bottom <= bottom

    companion object {
        fun at(left: Double, top: Double, size: PlaneSize): PlaneBox =
            PlaneBox(left, top, left + size.width, top + size.height)
    }
}

data class ExploreMapFrame(val width: Double, val topInset: Double, val openMapWidth: Double = OPEN_MAP_WIDTH) {
    val size: PlaneSize get() = PlaneSize(width, topInset + BODY_HEIGHT)

    val station: PlanePoint get() = PlanePoint(width / 2, topInset + STATION_DROP)

    val pinArea: PlaneBox
        get() = PlaneBox(EDGE, maxOf(topInset, EDGE), width - EDGE, size.height - EDGE)

    val occupied: List<PlaneBox>
        get() {
            val side = Space.pt16.value.toDouble()
            val hit = Size.hit.value.toDouble()
            val half = STATION_BOX / 2
            return listOf(
                PlaneBox.at(side, topInset, PlaneSize(hit, hit)),
                PlaneBox.at(width - side - openMapWidth, topInset, PlaneSize(openMapWidth, hit)),
                PlaneBox.at(0.0, size.height - legalBox.height, legalBox),
                PlaneBox.at(station.x - half, station.y - half, PlaneSize(STATION_BOX, STATION_BOX)),
            )
        }

    fun pin(offset: PlaneSize): PlaneBox = PlaneBox.at(
        left = station.x + offset.width - pinBox.width / 2,
        top = station.y + offset.height - pinBox.height,
        size = pinBox,
    )

    companion object {
        const val BODY_HEIGHT = 230.0
        const val STATION_DROP = 135.0
        const val STATION_BOX = 58.0
        const val OPEN_MAP_WIDTH = 130.0
        const val EDGE = 4.0
        val legalBox = PlaneSize(width = 90.0, height = 20.0)
        val pinBox = PlaneSize(width = 34.0, height = 40.0)
    }
}

data class ExploreMapPlan(val frame: ExploreMapFrame, val scale: MapScale, val places: List<PlaceSummary>) {
    val center: Coordinate
        get() = scale.coordinate(
            PlaneSize(frame.size.width / 2 - frame.station.x, frame.size.height / 2 - frame.station.y),
        )

    fun point(of: Coordinate): PlanePoint {
        val offset = scale.offset(of)
        return PlanePoint(frame.station.x + offset.width, frame.station.y + offset.height)
    }

    companion object {
        const val GOAL = 6
        const val ALONE = 4.0
        val close = listOf(2.0, 2.5, 3.0, 3.5, 4.0, 4.5, 5.0, 5.5, 6.0, 6.5, 7.0, 7.5, 8.0)
        val far = listOf(9, 10, 11, 12, 13, 14, 16, 18, 20, 22, 24, 26, 28, 30, 32, 36, 40, 44, 48, 52)
            .map { it.toDouble() }

        fun of(station: Coordinate, places: List<PlaceSummary>, frame: ExploreMapFrame): ExploreMapPlan {
            val walks = places.filter { it.stops == null }
            val options = { steps: List<Double> ->
                steps.map { step ->
                    val scale = MapScale(station, step)
                    ExploreMapPlan(frame, scale, fitting(walks, scale, frame))
                }
            }
            val near = options(close)
            val most = near.maxOf { it.places.size }
            val best = if (most > 0) {
                near.first { it.places.size == most }
            } else {
                options(far).firstOrNull { it.places.isNotEmpty() }
            }
            return best ?: ExploreMapPlan(frame, MapScale(station, ALONE), emptyList())
        }

        fun fitting(places: List<PlaceSummary>, scale: MapScale, frame: ExploreMapFrame): List<PlaceSummary> {
            val taken = frame.occupied.toMutableList()
            val chosen = mutableListOf<PlaceSummary>()
            for (place in places) {
                if (chosen.size == GOAL) break
                val box = frame.pin(scale.offset(place.coordinate))
                if (box in frame.pinArea && taken.none(box::intersects)) {
                    taken += box
                    chosen += place
                }
            }
            return chosen
        }
    }
}

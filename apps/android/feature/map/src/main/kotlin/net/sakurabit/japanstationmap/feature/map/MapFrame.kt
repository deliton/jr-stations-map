package net.sakurabit.japanstationmap.feature.map

import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.PlanePoint
import kotlin.math.abs
import kotlin.math.hypot

data class MapFrame(
    val toWorld: Affine,
) {
    val toScreen: Affine = toWorld.inverted()

    val scale: Double
        get() = WORLD / hypot(toWorld.a, toWorld.b)

    fun point(place: Coordinate): PlanePoint = toScreen.apply(worldSpot(place))

    fun drift(other: MapFrame): Affine = toWorld.then(other.toScreen)

    companion object {
        const val RULER = 100.0
        const val WORLD = 1_000_000.0

        fun around(
            middle: PlanePoint,
            place: (PlanePoint) -> Coordinate?,
        ): MapFrame? {
            val marks =
                listOf(middle, PlanePoint(middle.x + RULER, middle.y), PlanePoint(middle.x, middle.y + RULER))
            val corners = marks.mapNotNull(place).map(::worldSpot)
            if (corners.size != marks.size) return null
            val across = (corners[1] - corners[0]) / RULER
            val down = (corners[2] - corners[0]) / RULER
            val turn = Affine(across.x, across.y, down.x, down.y, corners[0].x, corners[0].y)
            if (abs(turn.area) == 0.0) return null
            return MapFrame(Affine.moving(PlanePoint(-middle.x, -middle.y)).then(turn))
        }

        fun worldSpot(place: Coordinate): PlanePoint = spot(place) * WORLD

        fun place(worldSpot: PlanePoint): Coordinate = worldPlace(worldSpot / WORLD)
    }
}

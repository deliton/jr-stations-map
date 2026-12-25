package net.sakurabit.japanstationmap.feature.map

import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.floor
import kotlin.math.log2
import kotlin.math.max

data class LineWeight(
    val line: Double,
) {
    val express: Double
        get() = clamped(line / OPENING, FARTHEST_EXPRESS, 1.0)
    val expressCore: Double get() = ShinkansenLook.CORE * express
    val expressCasing: Double get() = ShinkansenLook.CASING * express
    val hasCasing: Boolean get() = line > THINNEST
    val casing: Double get() = line * CASING_SHARE
    val lane: Double get() = line + GAP
    val dot: Double get() = MapSize.STATION_DOT * max(SMALLEST_DOT, line / WIDEST)
    val linkEdge: Double get() = line * LINK_EDGE
    val linkCore: Double get() = line * LINK_CORE

    companion object {
        const val WIDEST = 10.0
        const val THINNEST = 3.5
        const val OPENING = 8.0
        const val OPENING_POINTS_PER_KILOMETER = 24.0
        const val GROWTH = 1.75
        const val CASING_SHARE = 1.5
        const val GAP = 1.0
        const val SMALLEST_DOT = 0.6
        const val FARTHEST_EXPRESS = 0.75
        const val LINK_EDGE = 0.9
        const val LINK_CORE = 0.45
        val close = LineWeight(WIDEST)
        val opening = LineWeight(OPENING)

        fun at(
            scale: Double,
            latitude: Double,
        ): LineWeight {
            val kilometers = 360 * METERS_PER_DEGREE * cos(latitude * PI / 180) / 1000
            val zoom = log2(scale / kilometers / OPENING_POINTS_PER_KILOMETER)
            if (!zoom.isFinite()) return LineWeight(THINNEST)
            return LineWeight(floor(clamped(OPENING + GROWTH * zoom, THINNEST, WIDEST) * 2 + 0.5) / 2)
        }
    }
}

object MapSize {
    const val STATION_DOT = 23.0
    const val HIT = 44.0
    const val HUB = 54.0
    const val ICON = 20.0
}

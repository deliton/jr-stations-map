package net.sakurabit.japanstationmap.feature.map

import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.floor
import kotlin.math.log10
import kotlin.math.pow

data class RulerMark(
    val meters: Double,
    val length: Double,
) {
    companion object {
        const val LONGEST = 96.0
        private val steps = listOf(5.0, 2.5, 1.0)

        fun fitting(
            sight: MapSight,
            longest: Double = LONGEST,
        ): RulerMark {
            val metersPerPoint = 360 * METERS_PER_DEGREE * cos(sight.center.latitude * PI / 180) / sight.scale
            val most = longest * metersPerPoint
            val ten = 10.0.pow(floor(log10(most)))
            val meters = steps.first { it * ten <= most } * ten
            return RulerMark(meters, meters / metersPerPoint)
        }
    }
}

class MapRuler {
    var mark by mutableStateOf<RulerMark?>(null)
        private set
    var changes by mutableIntStateOf(0)
        private set

    fun follow(
        last: MapSight?,
        next: MapSight,
    ) {
        if (last == null || abs(next.scale / last.scale - 1) < STILL) return
        mark = RulerMark.fitting(next)
        changes += 1
    }

    fun hide() {
        mark = null
    }

    private companion object {
        const val STILL = 0.0005
    }
}

package net.sakurabit.japanstationmap.feature.places

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.runtime.Composable
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.Modifier
import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.MapRegion
import net.sakurabit.japanstationmap.core.data.PlanePoint
import net.sakurabit.japanstationmap.core.data.PlaneSize
import net.sakurabit.japanstationmap.core.design.JRColor
import kotlin.math.PI
import kotlin.math.ln
import kotlin.math.log2
import kotlin.math.tan

typealias StillMapBackground = @Composable (StillMapCamera, Modifier) -> Unit

val LocalStillMap = staticCompositionLocalOf<StillMapBackground> {
    { _, modifier -> Box(modifier.background(JRColor.MapBg.color)) }
}

data class StillMapCamera(val center: Coordinate, val zoom: Double) {
    private val world: Double get() = TILE * Math.pow(2.0, zoom)

    fun point(of: Coordinate, size: PlaneSize): PlanePoint = PlanePoint(
        x = size.width / 2 + (across(of) - across(center)) * world,
        y = size.height / 2 + (down(of) - down(center)) * world,
    )

    companion object {
        const val TILE = 512.0

        fun showing(region: MapRegion, size: PlaneSize): StillMapCamera {
            val center = region.center
            val north = down(center.copy(latitude = center.latitude + region.latitudeSpan / 2))
            val south = down(center.copy(latitude = center.latitude - region.latitudeSpan / 2))
            val world = minOf(size.width * DEGREES / region.longitudeSpan, size.height / (south - north))
            return StillMapCamera(center, log2(world / TILE))
        }

        private const val DEGREES = 360.0

        private fun across(point: Coordinate): Double = point.longitude / DEGREES

        private fun down(point: Coordinate): Double =
            -ln(tan(PI / 4 + point.latitude * PI / DEGREES)) / (2 * PI)
    }
}

object PlaceMapFrame {
    const val MINIMUM_SPAN = 0.006
    private const val ROOM = 1.6

    fun region(center: Coordinate, others: List<Coordinate>): MapRegion {
        val all = listOf(center) + others
        val south = all.minOf { it.latitude }
        val north = all.maxOf { it.latitude }
        val west = all.minOf { it.longitude }
        val east = all.maxOf { it.longitude }
        return MapRegion(
            center = Coordinate((south + north) / 2, (west + east) / 2),
            latitudeSpan = maxOf((north - south) * ROOM, MINIMUM_SPAN),
            longitudeSpan = maxOf((east - west) * ROOM, MINIMUM_SPAN),
        )
    }
}

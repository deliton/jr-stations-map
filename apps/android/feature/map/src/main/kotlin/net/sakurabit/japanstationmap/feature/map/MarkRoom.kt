package net.sakurabit.japanstationmap.feature.map

import android.graphics.Bitmap
import android.util.DisplayMetrics
import androidx.core.graphics.createBitmap
import net.sakurabit.japanstationmap.core.data.Coordinate

data class RoomSize(val width: Int, val height: Int, val anchor: String = "center") {
    val key: String get() = "room $width $height"

    fun picture(): Bitmap = createBitmap(width, height).apply { density = DisplayMetrics.DENSITY_DEFAULT }

    companion object {
        private const val SIDE = 2

        val station = around(MapSize.HIT, MapSize.HIT)
        val hub = around(MapSize.HUB, HubBox.HEIGHT)
        val place = around(MapPinLayout.PIN_WIDTH, MapPinLayout.PIN_HEIGHT, "bottom")
        val person = around(MapSize.ICON, MapSize.ICON)
        val all = listOf(station, hub, place, person)

        private fun around(width: Double, height: Double, anchor: String = "center") =
            RoomSize(width.toInt() + 2 * SIDE, height.toInt(), anchor)
    }
}

data class MarkRoom(val place: Coordinate, val size: RoomSize) {
    companion object {
        fun of(marks: MapMarks): List<MarkRoom> {
            val stations =
                marks.stations.map {
                    MarkRoom(it.place, if (it.id == marks.selected?.id) RoomSize.hub else RoomSize.station)
                }
            val places = marks.places.map { MarkRoom(it.coordinate, RoomSize.place) }
            val person = listOfNotNull(marks.user?.let { MarkRoom(it, RoomSize.person) })
            return stations + places + person
        }
    }
}

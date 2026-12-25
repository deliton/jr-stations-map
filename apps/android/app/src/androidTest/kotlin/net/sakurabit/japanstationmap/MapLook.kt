package net.sakurabit.japanstationmap

import android.graphics.Bitmap
import android.graphics.Color
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import kotlin.math.abs
import org.junit.Assert.assertTrue

class MapLook(private val phone: Phone) {
    val free: ClosedFloatingPointRange<Float>
        get() = phone.frame("map.status").bottom + 20 * phone.density..phone.frame("map.sheet").top - 40 * phone.density

    fun inView(prefix: String): Map<String, Rect> =
        phone.tagged(prefix).filterValues { phone.glass.contains(it.center) }

    fun checkMarks(name: String) {
        val pins = phone.rest { inView("map.place.").filterValues { it.center.y in free } }
        val stations = inView("map.station.").filterValues { it.center.y in free }
        val hub = phone.frame(KYOTO).center - Offset(0f, 33 * phone.density)
        phone.shoot(name)
        phone.until("ink where Kyoto stands") { ink(phone.picture(), hub) > 0.3f }
        val picture = phone.picture()
        val letters = stations.mapValues { (_, frame) -> strokes(picture, frame.center) }
        assertTrue("strokes under the stations $letters", letters.values.any { it >= 15 })
        assertTrue("no pin in view", pins.isNotEmpty())
        val warm = pins.mapValues { (_, frame) ->
            share(picture, around(frame.center, 16)) { Color.red(it) > 200 && Color.blue(it) < 100 }
        }
        assertTrue("colour of the pins $warm", warm.values.all { it > 0.1f })
    }

    private fun strokes(picture: Bitmap, station: Offset): Int {
        val top = (station.y + 22 * phone.density).toInt()
        val left = (station.x - 45 * phone.density).toInt().coerceAtLeast(0)
        val right = (station.x + 45 * phone.density).toInt().coerceAtMost(picture.width)
        val row = IntArray(right - left)
        return (top until top + (18 * phone.density).toInt()).maxOf { line ->
            picture.getPixels(row, 0, row.size, left, line, row.size, 1)
            val dark = row.map { it.isNear(0, 0, 0, 70) }
            dark.zipWithNext().count { (before, now) -> now && !before }
        }
    }

    private fun ink(picture: Bitmap, hub: Offset): Float =
        share(picture, around(hub, 14)) { it.isNear(0x0B, 0x12, 0x20) }

    private fun around(center: Offset, side: Int): Rect {
        val reach = Offset(side * phone.density, side * phone.density)
        return Rect(center - reach, center + reach)
    }

    private fun share(picture: Bitmap, frame: Rect, isWanted: (Int) -> Boolean): Float {
        val inside = frame.intersect(phone.glass)
        val pixels = IntArray(inside.width.toInt() * inside.height.toInt())
        val width = inside.width.toInt()
        picture.getPixels(pixels, 0, width, inside.left.toInt(), inside.top.toInt(), width, inside.height.toInt())
        return pixels.count(isWanted).toFloat() / pixels.size
    }

    companion object {
        const val KYOTO = "map.station.Q801046"
        const val NISHIOJI = "map.station.Q1071821"
    }
}

fun Int.isNear(red: Int, green: Int, blue: Int, reach: Int = 16) =
    abs(Color.red(this) - red) <= reach && abs(Color.green(this) - green) <= reach &&
        abs(Color.blue(this) - blue) <= reach

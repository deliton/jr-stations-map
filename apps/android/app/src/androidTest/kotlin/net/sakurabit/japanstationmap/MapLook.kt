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

    fun checkMarks() {
        val pins = phone.rest { inView("map.place.").filterValues { it.center.y in free } }
        val hub = phone.frame(KYOTO).center
        val dot = phone.frame(NISHIOJI).center
        phone.until("ink where Kyoto stands") { ink(phone.picture(), hub) > 0.3f }
        val picture = phone.picture()
        val name = share(picture, around(dot + Offset(0f, 30 * phone.density), 20, 8)) { it.isNear(0, 0, 0, 70) }
        assertTrue("letters under Nishioji $name", name > 0.04f)
        assertTrue("no pin in view", pins.isNotEmpty())
        val warm = pins.mapValues { (_, frame) ->
            share(picture, around(frame.center, 16)) { Color.red(it) > 200 && Color.blue(it) < 100 }
        }
        assertTrue("colour of the pins $warm", warm.values.all { it > 0.1f })
    }

    private fun ink(picture: Bitmap, hub: Offset): Float =
        share(picture, around(hub, 14)) { it.isNear(0x0B, 0x12, 0x20) }

    private fun around(center: Offset, wide: Int, tall: Int = wide): Rect {
        val reach = Offset(wide * phone.density, tall * phone.density)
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

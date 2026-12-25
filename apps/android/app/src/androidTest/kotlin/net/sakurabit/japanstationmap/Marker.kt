package net.sakurabit.japanstationmap

import android.graphics.Bitmap
import android.graphics.Color
import androidx.compose.ui.geometry.Offset
import kotlin.math.abs

class Marker(private val picture: Bitmap, private val middle: Offset, private val density: Float) {
    private val near = 14 * density
    private val far = 40 * density
    private val ring = around(24 * density).filter { (it - middle).getDistance() > 17 * density }

    fun dot(): Offset = checkNotNull(
        centre(around(near)) { place ->
            val color = colour(place)
            if (Color.blue(color) > 220 && Color.red(color) < 110) 1 else 0
        }
    ) { "no dot around $middle" }

    fun strength(): Float = ring.map { Color.red(colour(it)) }.average().toFloat()

    fun halo(other: Marker): Offset = checkNotNull(
        centre(around(far)) { abs(Color.red(colour(it)) - Color.red(other.colour(it))) }
    ) { "no halo around $middle" }

    private fun colour(place: Offset): Int = picture.getPixel(place.x.toInt(), place.y.toInt())

    private fun around(reach: Float): List<Offset> {
        val steps = -reach.toInt()..reach.toInt()
        return steps.flatMap { x -> steps.map { y -> middle + Offset(x.toFloat(), y.toFloat()) } }
            .filter { (it - middle).getDistance() <= reach }
    }

    private fun centre(places: List<Offset>, weight: (Offset) -> Int): Offset? {
        var sum = Offset.Zero
        var total = 0
        for (place in places) {
            val share = weight(place)
            sum += (place - middle) * share.toFloat()
            total += share
        }
        return if (total == 0) null else middle + sum / total.toFloat()
    }
}

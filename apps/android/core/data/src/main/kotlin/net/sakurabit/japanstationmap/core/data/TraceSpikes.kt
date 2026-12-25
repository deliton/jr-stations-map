package net.sakurabit.japanstationmap.core.data

import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.hypot
import kotlin.math.min

object TraceSpikes {
    private const val REACH = 1_500.0
    private const val COSINE = -0.9

    fun isSpike(before: Coordinate, tip: Coordinate, after: Coordinate): Boolean {
        val scale = cos(tip.latitude * PI / 180)
        val inEast = (tip.longitude - before.longitude) * scale
        val inNorth = tip.latitude - before.latitude
        val outEast = (after.longitude - tip.longitude) * scale
        val outNorth = after.latitude - tip.latitude
        val lengths = hypot(inEast, inNorth) * hypot(outEast, outNorth)
        if (lengths <= 0) return true
        val turn = (inEast * outEast + inNorth * outNorth) / lengths
        return turn < COSINE && min(before.meters(tip), tip.meters(after)) < REACH
    }

    fun removed(path: List<Coordinate>): List<Coordinate> {
        val clean = ArrayList<Coordinate>(path.size)
        for (point in path) {
            clean += point
            while (clean.size > 2 && isSpike(clean[clean.size - 3], clean[clean.size - 2], clean[clean.size - 1])) {
                clean.removeAt(clean.size - 2)
            }
        }
        return clean
    }
}

package net.sakurabit.japanstationmap.feature.station

import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableDoubleStateOf
import androidx.compose.runtime.setValue
import kotlinx.coroutines.delay
import kotlin.math.abs
import kotlin.math.max

data class PageHeights(val content: Double, val view: Double)

data class PinPlan(val offset: Double, val stretch: Double, val filler: Double) {
    companion object {
        fun of(gap: Double, heights: PageHeights): PinPlan {
            val offset = max(0.0, gap)
            val stretch = max(0.0, -gap)
            return PinPlan(offset, stretch, max(0.0, offset + heights.view - heights.content - stretch))
        }
    }
}

class PagePin {
    var stretch: Double by mutableDoubleStateOf(0.0)
        private set
    var filler: Double by mutableDoubleStateOf(0.0)
        private set
    var target: Double = 0.0
        private set
    var heights: PageHeights = PageHeights(0.0, 0.0)
    var scrollTo: suspend (Double) -> Unit = {}
    val tops: MutableMap<String, Double> = mutableMapOf()
    private var landing: String? = null

    fun claimLanding(id: String): Boolean {
        if (landing != id) return false
        landing = null
        return true
    }

    suspend fun align(id: String, anchor: Double) {
        landing = id
        val first = steadyTop(id) ?: return
        val plan = PinPlan.of(first - anchor, heights)
        stretch = plan.stretch
        filler = plan.filler
        var next = plan.offset
        repeat(PATIENCE) {
            target = next
            scrollTo(target)
            val top = steadyTop(id)
            if (top == null || abs(top - anchor) < TOLERANCE) return
            next += top - anchor
        }
    }

    private suspend fun steadyTop(id: String): Double? {
        var last: Double? = null
        repeat(PATIENCE) {
            delay(FRAME_MILLIS)
            val top = tops[id]
            if (top != null && top == last) return top
            last = top
        }
        return last
    }

    companion object {
        const val TOLERANCE = 0.5
        const val FRAME_MILLIS = 17L
        const val PATIENCE = 40
    }
}

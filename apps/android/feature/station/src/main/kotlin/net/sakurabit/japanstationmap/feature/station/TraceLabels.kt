package net.sakurabit.japanstationmap.feature.station

import net.sakurabit.japanstationmap.core.data.PlanePoint
import net.sakurabit.japanstationmap.core.data.PlaneSize
import kotlin.math.max

data class PlaneBox(val left: Double, val top: Double, val width: Double, val height: Double) {
    val right: Double get() = left + width
    val bottom: Double get() = top + height
    val middleX: Double get() = left + width / 2
    val middleY: Double get() = top + height / 2

    fun inset(across: Double, down: Double): PlaneBox =
        PlaneBox(left + across, top + down, width - across * 2, height - down * 2)

    operator fun contains(point: PlanePoint): Boolean =
        point.x >= left && point.x < right && point.y >= top && point.y < bottom

    operator fun contains(box: PlaneBox): Boolean =
        box.left >= left && box.right <= right && box.top >= top && box.bottom <= bottom

    fun intersects(box: PlaneBox): Boolean =
        left < box.right && box.left < right && top < box.bottom && box.top < bottom
}

data class TraceName(val size: PlaneSize, val isMain: Boolean)

class TraceLabels(private val size: PlaneSize, private val line: List<PlanePoint>, private val rings: List<PlaneBox>) {
    fun place(names: List<TraceName>): List<PlaneBox?> {
        val placed = mutableListOf<PlaneBox>()
        return names.mapIndexed { index, name ->
            val others = rings.filterIndexed { other, _ -> other != index } + placed
            val best = candidates(name.size, rings[index], size)
                .mapIndexed { rank, box -> Ranked(cost(box, others) + rank * RANK_COST, box) }
                .minBy { it.cost }
            best.box.takeIf { name.isMain || best.cost < BRANCH_LIMIT }?.also(placed::add)
        }
    }

    fun cost(box: PlaneBox, taken: List<PlaneBox>): Double {
        val inside = PlaneBox(0.0, 0.0, size.width, size.height).inset(EDGE.width - 1, EDGE.height)
        val reach = box.inset(-CLEARANCE.width, -CLEARANCE.height)
        val covered = line.count { it in reach }
        val clashes = taken.count(box::intersects)
        return covered + clashes * CLASH_COST + if (box in inside) 0.0 else OUTSIDE_COST
    }

    private class Ranked(val cost: Double, val box: PlaneBox)

    companion object {
        val EDGE = PlaneSize(8.0, 3.0)
        val CLEARANCE = PlaneSize(2.0, 1.0)
        const val RING_GAP = 4.0
        const val FAR_GAP = 18.0
        const val BRANCH_LIMIT = 8.0
        private const val RANK_COST = 0.5
        private const val CLASH_COST = 200.0
        private const val OUTSIDE_COST = 400.0
        private const val COLUMN_SHIFT = 3.0

        fun candidates(text: PlaneSize, ring: PlaneBox, size: PlaneSize): List<PlaneBox> {
            val middle = ring.middleY - text.height / 2
            val sides = listOf(ring.right + RING_GAP, ring.left - RING_GAP - text.width).map { PlanePoint(it, middle) }
            return (sides + stacked(text, ring, size)).map { PlaneBox(it.x, it.y, text.width, text.height) }
        }

        private fun stacked(text: PlaneSize, ring: PlaneBox, size: PlaneSize): List<PlanePoint> {
            val columns = listOf(
                ring.middleX - text.width / 2,
                ring.middleX + COLUMN_SHIFT,
                ring.middleX - COLUMN_SHIFT - text.width,
            )
            val limit = max(EDGE.width, size.width - EDGE.width - text.width)
            return listOf(RING_GAP - 1, FAR_GAP).flatMap { gap ->
                columns.map { it.coerceIn(EDGE.width, limit) }.flatMap { column ->
                    listOf(ring.top - gap - text.height, ring.bottom + gap).map { PlanePoint(column, it) }
                }
            }
        }
    }
}

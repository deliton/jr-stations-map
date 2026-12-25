package net.sakurabit.japanstationmap.feature.station

import net.sakurabit.japanstationmap.core.data.LineStop
import kotlin.math.abs

enum class StretchRole { Previous, Current, Next }

data class StretchCell(
    val index: Int,
    val role: StretchRole,
    val stop: LineStop?,
    val hasLineBefore: Boolean,
    val hasLineAfter: Boolean,
    val isVisible: Boolean,
) {
    val isSelected: Boolean get() = role == StretchRole.Current
}

data class LineStretch private constructor(
    val stops: List<LineStop>,
    val isLoop: Boolean,
    val here: Int,
    val focus: Int = here,
    val center: Int = here,
    val travel: StretchTravel = StretchTravel(),
) {
    val isMoving: Boolean get() = travel.isMoving
    val isLeaving: Boolean get() = travel.isLeaving
    val moves: Int get() = travel.moves
    val highlighted: Int get() = if (isMoving) center else focus
    val position: Int get() = wrapped(highlighted) + 1
    val atStart: Boolean get() = !contains(focus - 1)
    val atEnd: Boolean get() = !contains(focus + 1)
    val isCentered: Boolean get() = center == focus
    val isOnBranch: Boolean get() = stops.last().branch != null && stops.first().branch == null
    val window: List<Int> get() = (center - REACH..center + REACH).filter { isLoop || it in -1..stops.size }

    operator fun contains(index: Int): Boolean = isLoop || index in stops.indices

    fun stop(index: Int): LineStop? = if (contains(index)) stops[wrapped(index)] else null

    fun isHere(index: Int): Boolean = contains(index) && wrapped(index) == here

    fun cell(index: Int): StretchCell = StretchCell(
        index = index,
        role = role(index),
        stop = stop(index),
        hasLineBefore = contains(index) && contains(index - 1),
        hasLineAfter = contains(index) && contains(index + 1),
        isVisible = abs(index - center) <= 1,
    )

    private fun role(index: Int): StretchRole = when {
        index == highlighted -> StretchRole.Current
        index < highlighted -> StretchRole.Previous
        else -> StretchRole.Next
    }

    fun canMove(index: Int): Boolean = !isLeaving && index != focus && contains(index)

    fun canOpen(index: Int): Boolean = canMove(index) && index != highlighted

    fun depart(index: Int, leaving: Boolean = false): LineStretch {
        if (!canMove(index)) return this
        return copy(
            center = if (index > focus) index - 1 else index + 1,
            focus = index,
            travel = StretchTravel(isMoving = true, isLeaving = leaving, moves = moves + 1),
        )
    }

    fun arrive(): LineStretch = copy(travel = travel.copy(isMoving = false))

    fun settle(): LineStretch = arrive().copy(center = focus)

    fun returnHere(): LineStretch =
        copy(focus = here, travel = travel.copy(isLeaving = false)).settle()

    fun landed(): LineStretch =
        copy(here = wrapped(focus), travel = travel.copy(isMoving = false, isLeaving = false))

    private fun wrapped(index: Int): Int = index.mod(stops.size)

    companion object {
        const val REACH = 4

        fun of(stops: List<LineStop>, stationId: String, isLoop: Boolean = false): LineStretch? {
            val path = StretchPath.stops(stationId, stops)
            val here = path.indexOfFirst { it.station.id == stationId }
            if (here < 0) return null
            return LineStretch(stops = path, isLoop = isLoop && path.size > 2, here = here)
        }
    }
}

data class StretchTravel(
    val isMoving: Boolean = false,
    val isLeaving: Boolean = false,
    val moves: Int = 0,
)

object StretchPath {
    private data class Trunk(val stops: List<LineStop>, val index: Int)

    fun stops(stationId: String, stops: List<LineStop>): List<LineStop> {
        val branch = stops.firstOrNull { it.station.id == stationId }?.branch
        val own = stops.filter { it.branch == branch }
        return before(own, stops) + own + after(own, stops)
    }

    private fun before(own: List<LineStop>, stops: List<LineStop>): List<LineStop> {
        val first = own.firstOrNull()?.takeIf { it.branch != null }
        val main = first?.leaves?.let { trunk(it, stops, first.branch) } ?: return emptyList()
        return before(main.stops, stops) + main.stops.take(main.index + 1)
    }

    private fun after(own: List<LineStop>, stops: List<LineStop>): List<LineStop> {
        val last = own.lastOrNull()
        val main = last?.rejoins?.let { trunk(it, stops, last.branch) } ?: return emptyList()
        return main.stops.drop(main.index) + after(main.stops, stops)
    }

    private fun trunk(stationId: String, stops: List<LineStop>, besides: String?): Trunk? {
        val stop = stops.firstOrNull { it.station.id == stationId && it.branch != besides } ?: return null
        val own = stops.filter { it.branch == stop.branch }
        return Trunk(own, own.indexOfFirst { it.station.id == stationId })
    }
}

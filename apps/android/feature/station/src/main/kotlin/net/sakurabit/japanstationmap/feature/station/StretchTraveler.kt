package net.sakurabit.japanstationmap.feature.station

import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.FiniteAnimationSpec
import androidx.compose.runtime.Stable
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.launch
import net.sakurabit.japanstationmap.core.data.LineStop
import net.sakurabit.japanstationmap.core.design.Motion

@Stable
class StationLineActions(
    val scope: CoroutineScope,
    val pin: PagePin,
    val onDepart: (LineStop) -> Unit = {},
    val onLeave: suspend (StationDeparture) -> Boolean = { true },
    val onOpenPage: (String) -> Unit = {}
) {
    var isFrontPage: () -> Boolean = { true }
}

@Stable
class StretchMotion(stretch: LineStretch) {
    private val centerPlace = Animatable(stretch.center.toFloat())
    private val markerPlace = Animatable(stretch.focus.toFloat())

    val center: Float get() = centerPlace.value
    val marker: Float get() = markerPlace.value

    suspend fun move(stretch: LineStretch, animation: FiniteAnimationSpec<Float>) = coroutineScope {
        launch { centerPlace.animateTo(stretch.center.toFloat(), animation) }
        launch { markerPlace.animateTo(stretch.focus.toFloat(), animation) }
    }

    suspend fun snap(stretch: LineStretch) {
        centerPlace.snapTo(stretch.center.toFloat())
        markerPlace.snapTo(stretch.focus.toFloat())
    }
}

@Stable
class StretchTraveler(
    private val lineId: String,
    private val state: StationPageState,
    private val actions: StationLineActions,
    private val reduceMotion: Boolean
) {
    val motion = StretchMotion(state.stretch(lineId))

    private var stretch: LineStretch
        get() = state.stretch(lineId)
        set(value) = state.setStretch(lineId, value)

    fun back() = step(stretch.focus - 1)

    fun forward() = step(stretch.focus + 1)

    fun open(index: Int) {
        val stop = stretch.stop(index)
        when {
            stop == null || !stretch.canOpen(index) -> return

            stretch.isHere(index) -> step(index)

            else -> {
                actions.onDepart(stop)
                move(index, leaving = true) { leave(stop) }
            }
        }
    }

    suspend fun land() {
        if (stretch.isMoving || stretch.isCentered) return
        stretch = stretch.settle()
        motion.move(stretch, StationMotion.lateGlide)
    }

    private fun step(index: Int) = move(index, leaving = false, onArrival = ::settle)

    private fun move(index: Int, leaving: Boolean, onArrival: suspend () -> Unit) {
        if (!stretch.canMove(index)) return
        stretch = stretch.depart(index, leaving)
        val moves = stretch.moves
        actions.scope.launch {
            if (reduceMotion) {
                stretch = stretch.settle()
                motion.snap(stretch)
            } else {
                motion.move(stretch, StationMotion.travel)
                if (stretch.moves != moves) return@launch
                stretch = stretch.arrive()
            }
            onArrival()
        }
    }

    private suspend fun settle() {
        stretch = stretch.settle()
        if (reduceMotion) motion.snap(stretch) else motion.move(stretch, StationMotion.glide)
    }

    private suspend fun leave(stop: LineStop) {
        val departure = state.departure(lineId, stop) ?: return
        if (actions.onLeave(departure)) return
        stretch = stretch.returnHere()
        motion.move(stretch, Motion.respecting(reduceMotion, StationMotion.glide))
    }
}

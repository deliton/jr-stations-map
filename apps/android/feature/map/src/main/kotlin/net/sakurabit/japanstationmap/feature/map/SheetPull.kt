package net.sakurabit.japanstationmap.feature.map

import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.AnimationSpec
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableDoubleStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import kotlin.math.max
import kotlin.math.min

sealed interface SheetDrag {
    data class Moved(
        val distance: Double,
    ) : SheetDrag

    data class Ended(
        val distance: Double,
        val speed: Double,
    ) : SheetDrag

    data object Cancelled : SheetDrag
}

enum class SheetRelease {
    Rest,
    Open,
    Close,
}

data class SheetActions(
    val open: (() -> Unit)?,
    val close: () -> Unit,
)

class SheetPull(
    travel: Double = 0.0,
) {
    var travel by mutableDoubleStateOf(travel)
        private set
    var isOpening by mutableStateOf(false)
        private set
    var rest by mutableDoubleStateOf(0.0)
    var full by mutableDoubleStateOf(0.0)

    val ceiling: Double get() = if (full > 0) full * TALLEST else Double.POSITIVE_INFINITY
    val room: Double get() = max(full - rest, 0.0)
    val lift: Double get() = min(max(travel, 0.0), room)
    val drop: Double get() = min(max(-travel, 0.0), rest)
    val openPoint: Double get() = clamped(room / 3, 60.0, 200.0)
    val closePoint: Double get() = clamped(rest / 3, 40.0, 120.0)
    val reveal: Double get() = clamped((lift - openPoint) / FADE, 0.0, 1.0)
    val radius: Double get() = if (lift > 0) min(room - lift, CORNER) else CORNER

    fun follow(
        distance: Double,
        canOpen: Boolean,
    ) {
        if (!isOpening) travel = if (canOpen) distance else min(distance, 0.0)
    }

    fun release(
        distance: Double,
        speed: Double,
    ): SheetRelease =
        when {
            distance > 0 && passes(distance, speed, openPoint) -> SheetRelease.Open
            distance <= 0 && passes(-distance, -speed, closePoint) -> SheetRelease.Close
            else -> SheetRelease.Rest
        }

    suspend fun finish(
        drag: SheetDrag,
        actions: SheetActions,
        spring: AnimationSpec<Float>?,
    ) {
        if (isOpening) return
        val release = if (drag is SheetDrag.Ended) release(drag.distance, drag.speed) else SheetRelease.Rest
        when {
            release == SheetRelease.Open && actions.open != null -> fill(actions.open, spring)
            release == SheetRelease.Close -> actions.close()
            else -> glide(0.0, spring)
        }
    }

    fun reset() {
        travel = 0.0
        isOpening = false
    }

    private suspend fun fill(
        open: () -> Unit,
        spring: AnimationSpec<Float>?,
    ) {
        isOpening = true
        if (spring != null) glide(room, spring)
        open()
    }

    private suspend fun glide(
        target: Double,
        spring: AnimationSpec<Float>?,
    ) {
        if (spring != null) {
            Animatable(travel.toFloat()).animateTo(target.toFloat(), spring) { travel = value.toDouble() }
        }
        travel = target
    }

    companion object {
        const val FLICK = 800.0
        const val FLICK_TRAVEL = 24.0
        const val FADE = 160.0
        const val TALLEST = 0.75
        const val CORNER = 24.0

        private fun passes(
            distance: Double,
            speed: Double,
            point: Double,
        ): Boolean {
            if (speed <= -FLICK / 2) return false
            return distance >= point || (distance >= FLICK_TRAVEL && speed >= FLICK)
        }
    }
}

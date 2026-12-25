package net.sakurabit.japanstationmap.core.design

import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.DurationBasedAnimationSpec
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.tween
import androidx.compose.foundation.layout.Box
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.Stable
import androidx.compose.runtime.compositionLocalOf
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.unit.dp
import kotlinx.coroutines.delay

val LocalLoopProgress = compositionLocalOf<(() -> Float)?> { null }

val LocalHoldsMotion = compositionLocalOf { false }

@Composable
fun Shimmering(
    isAnimated: Boolean = true,
    modifier: Modifier = Modifier,
    content: @Composable () -> Unit,
) {
    val loading = stringResource(R.string.design_loading)
    Box(modifier.clearAndSetSemantics { contentDescription = loading }) {
        Looping(tween((Motion.SHIMMER_SECONDS * 1000).toInt(), easing = Motion.easeInOut), isAnimated, content)
    }
}

@Composable
fun Pulsing(
    isAnimated: Boolean,
    content: @Composable () -> Unit,
) {
    Looping(tween((Motion.PULSE_SECONDS * 1000).toInt(), easing = Motion.easeOut), isAnimated, content)
}

@Composable
fun Spinning(
    isAnimated: Boolean,
    content: @Composable () -> Unit,
) {
    Looping(tween((Motion.SPIN_SECONDS * 1000).toInt(), easing = Motion.linear), isAnimated, content)
}

@Composable
fun Looping(
    animation: DurationBasedAnimationSpec<Float>,
    isAnimated: Boolean,
    content: @Composable () -> Unit,
) {
    val isMoving = isAnimated && !reduceMotion() && !LocalHoldsMotion.current
    val progress = remember { Animatable(0f) }
    LaunchedEffect(isMoving) {
        progress.snapTo(0f)
        if (isMoving) progress.animateTo(1f, infiniteRepeatable(animation))
    }
    CompositionLocalProvider(
        LocalLoopProgress provides if (isMoving) ({ progress.value }) else null,
        content = content,
    )
}

@Stable
class RevealState(
    val order: Int,
    isShown: Boolean,
) {
    internal val shown = Animatable(if (isShown) 1f else 0f)
    internal var hasStarted by mutableStateOf(isShown)
    internal var isStill by mutableStateOf(false)
}

@Composable
fun rememberReveal(
    order: Int = 0,
    isAnimated: Boolean = true,
): RevealState {
    val state = remember { RevealState(order, isShown = !isAnimated) }
    val isStill = reduceMotion()
    LaunchedEffect(state) {
        if (state.hasStarted) return@LaunchedEffect
        state.hasStarted = true
        state.isStill = isStill
        if (!isStill) delay(Motion.staggerMillis(order))
        state.shown.animateTo(1f, Motion.respecting(isStill, Motion.screen()))
    }
    return state
}

fun Modifier.reveal(state: RevealState): Modifier =
    graphicsLayer {
        alpha = state.shown.value.coerceIn(0f, 1f)
        translationY = if (state.isStill) 0f else (1 - state.shown.value) * REVEAL_LIFT.toPx()
    }

private val REVEAL_LIFT = 12.dp

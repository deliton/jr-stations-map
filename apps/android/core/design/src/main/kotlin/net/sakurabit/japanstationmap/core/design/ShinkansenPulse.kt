package net.sakurabit.japanstationmap.core.design

import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.scale
import androidx.compose.ui.layout.layout
import androidx.compose.ui.unit.Constraints
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp

data class PulseLook(
    val scale: Float,
    val opacity: Float,
)

object ShinkansenPulseMotion {
    const val SECONDS = 2.0
    const val LINE = 2.0
    const val SPREAD = 14.0
    const val GLOW = 0.8
    const val GAP = 4.0
    private const val STEPS = 4

    val rests = listOf(PulseLook(1.35f, 0.55f), PulseLook(1.7f, 0.3f))

    fun moving(progress: Float): PulseLook {
        val eased = Motion.easeOut.transform(progress)
        return PulseLook(scale = 1 + eased, opacity = 0.8f * (1 - eased))
    }

    fun phase(
        time: Float,
        ring: Int,
    ): Float = (time + ring / 2f) % 1f

    val fading: List<Pair<Double, Double>> =
        (0..STEPS).map { step ->
            val distance = step.toDouble() / STEPS * SPREAD
            val strength = if (step == STEPS) 0.0 else GLOW * SoftStroke.normal(-distance / (SPREAD / 2))
            distance to strength
        }
}

@Composable
fun ShinkansenPulse(
    radius: Dp,
    modifier: Modifier = Modifier,
) {
    val isMoving = !reduceMotion() && !LocalHoldsMotion.current
    val ring = JRColor.ShinkansenRing.color
    val glow = JRColor.ShinkansenRingGlow.color
    val side = (radius + ShinkansenPulseMotion.GAP.dp) * 2
    if (isMoving) {
        val time = pulseTime()
        Canvas(modifier.size(side)) {
            repeat(ShinkansenPulseMotion.rests.size) { index ->
                val progress = ShinkansenPulseMotion.phase(time(), index)
                drawRing(ShinkansenPulseMotion.moving(progress), ring, glow)
            }
        }
    } else {
        Canvas(modifier.size(side)) {
            for (rest in ShinkansenPulseMotion.rests) drawRing(rest, ring, glow)
        }
    }
}

@Composable
private fun pulseTime(): () -> Float {
    val transition = rememberInfiniteTransition(label = "pulse")
    val time =
        transition.animateFloat(
            initialValue = 0f,
            targetValue = 1f,
            animationSpec =
                infiniteRepeatable(
                    animation = tween((ShinkansenPulseMotion.SECONDS * 1000).toInt(), easing = LinearEasing),
                    repeatMode = RepeatMode.Restart,
                ),
            label = "pulse",
        )
    return { time.value }
}

private fun DrawScope.drawRing(
    look: PulseLook,
    ring: Color,
    glow: Color,
) {
    val radius = size.minDimension / 2
    val reach = radius + ShinkansenPulseMotion.SPREAD.dp.toPx()
    val stops =
        ShinkansenPulseMotion.fading.map { (distance, opacity) ->
            val place = (radius + distance.dp.toPx()) / reach
            place to glow.copy(alpha = opacity.toFloat() * look.opacity)
        }
    val clear = radius / reach to glow.copy(alpha = 0f)
    val line = ShinkansenPulseMotion.LINE.dp.toPx()
    scale(look.scale) {
        drawCircle(
            brush = Brush.radialGradient(*(listOf(clear) + stops).toTypedArray(), radius = reach),
            radius = reach,
        )
        drawCircle(ring, radius - line / 2, alpha = look.opacity, style = Stroke(line))
    }
}

data class ShinkansenStopLook(
    val radius: Dp,
    val tag: TagSide? = TagSide.Right,
)

@Composable
fun ShinkansenStop(
    look: ShinkansenStopLook?,
    modifier: Modifier = Modifier,
    content: @Composable () -> Unit,
) {
    Box(modifier, contentAlignment = Alignment.Center) {
        if (look != null) ShinkansenPulse(look.radius, Modifier.unmeasured())
        content()
        if (look?.tag != null) ShinkansenTag(Modifier.tagPlace(look.radius, look.tag))
    }
}

private fun Modifier.unmeasured(): Modifier =
    layout { measurable, _ ->
        val placeable = measurable.measure(Constraints())
        layout(0, 0) { placeable.place(-placeable.width / 2, -placeable.height / 2) }
    }

private fun Modifier.tagPlace(
    radius: Dp,
    side: TagSide,
): Modifier {
    val (x, y) = ShinkansenTagFrame.corner(radius.value.toDouble())
    return offset(x = if (side == TagSide.Right) x.dp else -x.dp, y = y.dp).layout { measurable, _ ->
        val placeable = measurable.measure(Constraints())
        val left = if (side == TagSide.Right) 0 else -placeable.width
        layout(0, 0) { placeable.place(left, -placeable.height) }
    }
}

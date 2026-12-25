package net.sakurabit.japanstationmap.core.design

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.rotate
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp

data class HaloMotion(
    val fromScale: Float,
    val toScale: Float,
    val fromOpacity: Float,
)

@Composable
fun PulseHalo(
    color: Color,
    motion: HaloMotion,
    modifier: Modifier = Modifier,
) {
    val progress = LocalLoopProgress.current
    Box(
        modifier
            .graphicsLayer {
                val share = progress?.invoke()
                val size = if (share == null) 1f else motion.fromScale + (motion.toScale - motion.fromScale) * share
                scaleX = size
                scaleY = size
                alpha = if (share == null) Motion.RESTING_OPACITY else motion.fromOpacity * (1 - share)
            }.background(color, CircleShape),
    )
}

@Composable
fun UserLocationMarker(
    modifier: Modifier = Modifier,
    heading: Float? = null,
    isAnimated: Boolean = true,
) {
    val label = stringResource(R.string.design_your_location)
    Box(
        modifier = modifier.size(120.dp).clearAndSetSemantics { contentDescription = label },
        contentAlignment = Alignment.Center,
    ) {
        Pulsing(isAnimated) {
            PulseHalo(JRColor.LocationHalo.color, HaloMotion(0.55f, 1.9f, 0.55f), Modifier.size(52.dp))
        }
        if (heading != null) HeadingCone(Modifier.size(112.dp).rotate(heading))
        Disc(JRColor.OnColored.color, 28.dp)
        Disc(JRColor.Accent.color, 20.dp)
        Disc(JRColor.OnColored.color.copy(alpha = 0.9f), 8.dp)
    }
}

@Composable
private fun BoxScope.Disc(
    color: Color,
    diameter: Dp,
) {
    Box(Modifier.align(Alignment.Center).size(diameter).background(color, CircleShape))
}

object HeadingConeFrame {
    const val HALF_WIDTH = 20.2f
    const val UP = -90f
    const val SOLID_UNTIL = 0.15f
    const val OPACITY = 0.65f
}

@Composable
private fun HeadingCone(modifier: Modifier) {
    val accent = JRColor.Accent.color
    Canvas(modifier) {
        val radius = size.minDimension / 2
        drawArc(
            brush =
                Brush.radialGradient(
                    HeadingConeFrame.SOLID_UNTIL to accent.copy(alpha = HeadingConeFrame.OPACITY),
                    1f to accent.copy(alpha = 0f),
                    center = Offset(size.width / 2, size.height / 2),
                    radius = radius,
                ),
            startAngle = HeadingConeFrame.UP - HeadingConeFrame.HALF_WIDTH,
            sweepAngle = 2 * HeadingConeFrame.HALF_WIDTH,
            useCenter = true,
        )
    }
}

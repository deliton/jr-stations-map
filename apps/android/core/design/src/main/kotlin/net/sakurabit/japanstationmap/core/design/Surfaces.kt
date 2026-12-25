package net.sakurabit.japanstationmap.core.design

import androidx.compose.foundation.border
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.dropShadow
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Shape
import androidx.compose.ui.graphics.drawscope.ContentDrawScope
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.geometry.Size as DrawSize

data class JRShadow(
    val color: Color,
    val blur: Dp,
    val offsetY: Dp,
) {
    companion object {
        val pin = JRShadow(Color.Black.copy(alpha = 0.45f), blur = 8.dp, offsetY = 4.dp)
        val callout = JRShadow(Color.Black.copy(alpha = 0.5f), blur = 24.dp, offsetY = 8.dp)
        val hub = JRShadow(Color.Black.copy(alpha = 0.5f), blur = 14.dp, offsetY = 6.dp)
        val now = JRShadow(JRColor.LineKyotoEnd.resolve(false).copy(alpha = 0.45f), blur = 12.dp, offsetY = 4.dp)
        val timeline = JRShadow(JRColor.TimelineGlow.resolve(false), blur = 12.dp, offsetY = 0.dp)
    }
}

private const val SIGMA_PER_RADIUS = 0.57735f
private const val SIGMA_OFFSET = 0.5f

fun Modifier.jrShadow(
    shadow: JRShadow,
    shape: Shape,
): Modifier =
    dropShadow(shape) {
        val sigma = shadow.blur.toPx() / 2
        radius = maxOf(0f, (sigma - SIGMA_OFFSET) / SIGMA_PER_RADIUS)
        color = shadow.color
        offset = Offset(0f, shadow.offsetY.toPx())
    }

fun Modifier.innerBorder(
    width: Dp,
    color: Color,
    shape: Shape,
): Modifier = border(width, color, shape)

fun Modifier.bottomDivider(color: Color): Modifier =
    drawWithContent {
        drawContent()
        drawBottomLine(color)
    }

private fun ContentDrawScope.drawBottomLine(color: Color) {
    val thickness = 1.dp.toPx()
    drawRect(color, Offset(0f, size.height - thickness), DrawSize(size.width, thickness))
}

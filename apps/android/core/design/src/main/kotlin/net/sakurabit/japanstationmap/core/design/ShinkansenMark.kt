package net.sakurabit.japanstationmap.core.design

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.withTransform
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.unit.DpSize
import androidx.compose.ui.unit.dp
import androidx.compose.ui.geometry.Size as DrawSize

enum class TagSide {
    Right,
    Left,
}

private object TrainArt {
    const val WIDTH = 46f
    const val HEIGHT = 16f

    val speed =
        Path().apply {
            for ((start, end, height) in listOf(Triple(0f, 5f, 4.5f), Triple(1.5f, 6f, 8f), Triple(0f, 5f, 11.5f))) {
                moveTo(start, height)
                lineTo(end, height)
            }
        }

    val coach =
        Path().apply {
            moveTo(8f, 4f)
            cubicTo(8f, 3.4f, 8.4f, 3f, 9f, 3f)
            lineTo(23f, 3f)
            cubicTo(29f, 3f, 36f, 7.5f, 45f, 12.2f)
            lineTo(45f, 13f)
            lineTo(9f, 13f)
            cubicTo(8.4f, 13f, 8f, 12.6f, 8f, 12f)
            close()
        }

    val windows =
        Path().apply {
            for (left in listOf(11f, 15.4f, 19.8f)) addRect(Rect(Offset(left, 5.2f), DrawSize(2.6f, 2.2f)))
            moveTo(26f, 5.2f)
            lineTo(28.2f, 5.2f)
            cubicTo(30.8f, 5.8f, 33.2f, 7.4f, 35.2f, 9f)
            lineTo(26f, 9f)
            close()
        }

    val stripe =
        Path().apply {
            moveTo(8f, 10.4f)
            lineTo(38f, 10.4f)
        }
}

@Composable
fun ShinkansenTrain(
    hull: Color,
    window: Color,
    size: DpSize,
    modifier: Modifier = Modifier,
) {
    val stripe = JRColor.ShinkansenStripe.color
    Canvas(modifier.size(size).clipToBounds()) { drawTrain(hull, window, stripe) }
}

private fun DrawScope.drawTrain(
    hull: Color,
    window: Color,
    stripe: Color,
) {
    val scale = minOf(size.width / TrainArt.WIDTH, size.height / TrainArt.HEIGHT)
    withTransform({
        translate((size.width - TrainArt.WIDTH * scale) / 2, (size.height - TrainArt.HEIGHT * scale) / 2)
        scale(scale, scale, Offset.Zero)
    }) {
        drawPath(TrainArt.speed, hull, style = Stroke(width = 1.6f, cap = StrokeCap.Round))
        drawPath(TrainArt.coach, hull)
        drawPath(TrainArt.windows, window)
        drawPath(TrainArt.stripe, stripe, style = Stroke(width = 1.4f))
    }
}

data class TagBox(
    val x: Double,
    val y: Double,
    val width: Double,
    val height: Double,
)

object ShinkansenTagFrame {
    const val WIDTH = 76.0
    const val HEIGHT = 26.0
    const val EDGE = 2.0
    private const val HUB_RADIUS = 27.0

    fun corner(radius: Double): Pair<Double, Double> {
        val share = radius / HUB_RADIUS
        return 5 * share to -14 * share
    }

    fun box(
        radius: Double,
        side: TagSide = TagSide.Right,
    ): TagBox {
        val (x, y) = corner(radius)
        val left = if (side == TagSide.Right) x else -x - WIDTH
        return TagBox(left, y - HEIGHT, WIDTH, HEIGHT)
    }
}

@Composable
fun ShinkansenTag(modifier: Modifier = Modifier) {
    val edge = ShinkansenTagFrame.EDGE.dp
    val casing = JRColor.LineCasing.color
    val glow = JRShadow(JRColor.ShinkansenTagGlow.color.copy(alpha = 0.9f), blur = 12.dp, offsetY = 0.dp)
    val fill = Brush.horizontalGradient(listOf(JRColor.ShinkansenBright.color, JRColor.OnColored.color))
    CompositionLocalProvider(LocalFontScale provides 1f) {
        Row(
            modifier =
                modifier
                    .clearAndSetSemantics {}
                    .jrShadow(glow, RoundedCornerShape(Radius.pt11))
                    .background(casing, RoundedCornerShape(Radius.pt11))
                    .padding(edge)
                    .jrShadow(glow, RoundedCornerShape(Radius.pt11 - edge))
                    .background(fill, RoundedCornerShape(Radius.pt11 - edge))
                    .height(ShinkansenTagFrame.HEIGHT.dp - edge * 2)
                    .padding(start = Space.pt5, end = 7.dp),
            horizontalArrangement = Arrangement.spacedBy(Space.pt3),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            ShinkansenTrain(casing, JRColor.OnColored.color, DpSize(26.dp, 9.dp))
            JRText("新幹線", JRTextStyle.JpTag, casing, fit = TextFit.fixed)
        }
    }
}

@Composable
fun ShinkansenBadge(
    name: String,
    modifier: Modifier = Modifier,
) {
    val shape = ContinuousShape(Radius.pt8)
    val fill = Brush.horizontalGradient(listOf(JRColor.LineCasing.color, JRColor.ShinkansenNavy.color))
    Row(
        modifier =
            modifier
                .background(fill, shape)
                .innerBorder(1.dp, JRColor.ShinkansenBeam.color, shape)
                .padding(vertical = Space.pt6, horizontal = 11.dp),
        horizontalArrangement = Arrangement.spacedBy(Space.pt6),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        ShinkansenTrain(JRColor.OnColored.color, JRColor.ShinkansenNavy.color, DpSize(28.dp, 10.dp))
        JRText(name, JRTextStyle.Label, JRColor.OnColored.color)
    }
}

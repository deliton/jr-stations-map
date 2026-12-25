package net.sakurabit.japanstationmap.feature.places

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathMeasure
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.unit.dp
import net.sakurabit.japanstationmap.core.design.JRColor

private val kyoto = listOf(Offset(0f, 0.72f), Offset(0.5f, 0.5f), Offset(1f, 0.3f))
private val sagano = listOf(Offset(0.5f, 0.5f), Offset(0.38f, 0.2f), Offset(0.4f, 0f))
private val nara = listOf(Offset(0.5f, 0.5f), Offset(0.66f, 0.82f), Offset(0.7f, 1f))

@Composable
fun SplashMark(progress: () -> Float, modifier: Modifier = Modifier) {
    val tracks = listOf(
        kyoto to JRColor.LineKyoto.color,
        sagano to JRColor.LineSagano.color,
        nara to JRColor.LineNara.color,
    )
    val white = JRColor.OnDark.color
    val ink = JRColor.InkSurface.color
    Canvas(modifier.size(180.dp, 140.dp)) {
        val share = progress()
        for ((points, color) in tracks) track(points, color, share)
        dot(white, ink, share)
    }
}

private fun DrawScope.track(points: List<Offset>, color: Color, share: Float) {
    val whole = Path().apply {
        points.forEachIndexed { index, point ->
            val place = Offset(point.x * size.width, point.y * size.height)
            if (index == 0) moveTo(place.x, place.y) else lineTo(place.x, place.y)
        }
    }
    val measure = PathMeasure().apply { setPath(whole, forceClosed = false) }
    val drawn = Path()
    if (!measure.getSegment(0f, measure.length * share, drawn, startWithMoveTo = true)) return
    drawPath(drawn, color, style = Stroke(6.dp.toPx(), cap = StrokeCap.Round, join = StrokeJoin.Round))
}

private fun DrawScope.dot(fill: Color, ring: Color, share: Float) {
    val radius = 13.dp.toPx() * share
    val width = 5.dp.toPx() * share
    drawCircle(fill, radius)
    drawCircle(ring, radius - width / 2, style = Stroke(width))
}

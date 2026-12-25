package net.sakurabit.japanstationmap.feature.station

import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.text.TextLayoutResult
import androidx.compose.ui.text.TextMeasurer
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.drawText
import androidx.compose.ui.unit.Density
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.sin
import net.sakurabit.japanstationmap.core.data.PlanePoint
import net.sakurabit.japanstationmap.core.data.PlaneSize

private const val NETWORK_WIDTH = 1.5
private const val CASING_WIDTH = TraceSketch.LINE_WIDTH + 4
private const val HALO_REACH = 2.0
private const val HALO_STEPS = 8
private const val SAMPLE_STEP = 3.0

data class TraceColors(val line: Color, val bead: Color, val ground: Color, val network: Color, val label: Color)

data class TraceText(
    private val measurer: TextMeasurer,
    private val density: Density,
    private val isJapanese: Boolean,
    private val main: TextStyle,
    private val branch: TextStyle
) {
    val scale: Float get() = density.density

    fun measure(mark: TraceMark): TextLayoutResult = measurer.measure(
        text = StopName.short(mark.name.resolved(isJapanese)),
        style = if (mark.isMain) main else branch,
        density = density,
        maxLines = 1
    )

    fun size(text: TextLayoutResult) =
        PlaneSize((text.size.width / scale).toDouble(), (text.size.height / scale).toDouble())
}

class PlacedName(val text: TextLayoutResult, val corner: PlanePoint)

class TraceDrawing(private val colors: TraceColors, private val text: TraceText) {
    fun picture(sketch: TraceSketch, size: PlaneSize): TracePicture = TracePicture(
        sketch = sketch,
        colors = colors,
        names = names(sketch, size),
        scale = text.scale
    )

    private fun names(sketch: TraceSketch, size: PlaneSize): List<PlacedName> {
        val texts = sketch.marks.map(text::measure)
        val labels = TraceLabels(
            size = size,
            line = sketch.paths.flatMap { TraceCurve.samples(it, SAMPLE_STEP) },
            rings = sketch.marks.map { it.ring }
        )
        val boxes = labels.place(texts.zip(sketch.marks) { text, mark -> TraceName(this.text.size(text), mark.isMain) })
        return texts.zip(boxes).mapNotNull { (text, box) ->
            box?.let { PlacedName(text, PlanePoint(it.left, it.top)) }
        }
    }
}

class TracePicture(
    private val sketch: TraceSketch,
    private val colors: TraceColors,
    private val names: List<PlacedName>,
    private val scale: Float
) {
    private val network = Path().apply { sketch.nearby.forEach { addLine(it) } }
    private val curves = sketch.paths.map { points -> Path().apply { addCurve(points) } }

    fun draw(scope: DrawScope) = with(scope) {
        drawPath(network, colors.network, style = stroke(NETWORK_WIDTH))
        curves.forEach { drawPath(it, colors.ground, style = stroke(CASING_WIDTH)) }
        curves.forEach { drawPath(it, colors.line, style = stroke(TraceSketch.LINE_WIDTH)) }
        drawDots()
        names.forEach { drawName(it) }
    }

    private fun DrawScope.drawDots() {
        sketch.dotRadius?.let { radius ->
            sketch.dots.forEach { drawCircle(colors.bead, pixels(radius), offset(it)) }
        }
        sketch.marks.forEach { mark ->
            drawCircle(Color.White, pixels(mark.radius), offset(mark.point))
            drawCircle(
                colors.line,
                pixels(mark.radius),
                offset(mark.point),
                style = Stroke(pixels(TraceSketch.RING_WIDTH))
            )
        }
    }

    private fun DrawScope.drawName(name: PlacedName) {
        val corner = offset(name.corner)
        repeat(HALO_STEPS) { step ->
            val angle = 2 * PI * step / HALO_STEPS
            val shift = Offset(pixels(cos(angle) * HALO_REACH), pixels(sin(angle) * HALO_REACH))
            drawText(name.text, colors.ground, corner + shift)
        }
        drawText(name.text, colors.label, corner)
    }

    private fun Path.addLine(points: List<PlanePoint>) {
        points.forEachIndexed { index, point ->
            val end = offset(point)
            if (index == 0) moveTo(end.x, end.y) else lineTo(end.x, end.y)
        }
    }

    private fun Path.addCurve(points: List<PlanePoint>) {
        val start = offset(points.first())
        moveTo(start.x, start.y)
        TraceCurve.bends(points).forEach { bend ->
            val first = offset(bend.first)
            val second = offset(bend.second)
            val end = offset(bend.end)
            cubicTo(first.x, first.y, second.x, second.y, end.x, end.y)
        }
    }

    private fun stroke(width: Double) = Stroke(pixels(width), cap = StrokeCap.Round, join = StrokeJoin.Round)

    private fun pixels(points: Double): Float = (points * scale).toFloat()

    private fun offset(point: PlanePoint) = Offset(pixels(point.x), pixels(point.y))
}

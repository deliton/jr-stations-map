package net.sakurabit.japanstationmap.core.design

import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.drawscope.ContentDrawScope
import androidx.compose.ui.layout.AlignmentLine
import androidx.compose.ui.layout.FirstBaseline
import androidx.compose.ui.layout.IntrinsicMeasurable
import androidx.compose.ui.layout.IntrinsicMeasureScope
import androidx.compose.ui.layout.Measurable
import androidx.compose.ui.layout.MeasureResult
import androidx.compose.ui.layout.MeasureScope
import androidx.compose.ui.node.DrawModifierNode
import androidx.compose.ui.node.LayoutModifierNode
import androidx.compose.ui.node.ModifierNodeElement
import androidx.compose.ui.text.TextLayoutResult
import androidx.compose.ui.text.drawText
import androidx.compose.ui.unit.Constraints
import androidx.compose.ui.unit.TextUnit
import kotlin.math.ceil
import kotlin.math.roundToInt

data class LineFrame(val size: Float, val ascent: Float, val height: Float, val spacing: Float) {
    val pitch: Int get() = (height + spacing).roundToInt()

    val wholePitch: Float get() = (pitch - ROUNDING_SLACK) / size

    val relativePitch: Float get() = (height + spacing) / size

    fun total(measured: Int, scale: Float = 1f): Int {
        if (measured == 0 || pitch == 0) return measured
        val lines = (measured / (pitch * scale)).roundToInt()
        return ceil((lines * height + (lines - 1) * spacing) * scale - ROUNDING_SLACK).toInt()
    }

    private companion object {
        const val ROUNDING_SLACK = 0.01f
    }
}

class DrawnText {
    private var layout: TextLayoutResult? = null
    var scale = 1f
        private set
    var rebalanced: TextLayoutResult? = null
        private set

    val shift: Float get() = (layout?.firstBaseline ?: 0f) - (rebalanced?.firstBaseline ?: 0f)

    fun update(newLayout: TextLayoutResult, size: TextUnit) {
        if (newLayout === layout) return
        layout = newLayout
        scale = newLayout.layoutInput.style.fontSize.value / size.value
        rebalanced = LastLine.rebalanced(newLayout)
    }
}

fun Modifier.framed(frame: LineFrame, drawn: DrawnText, color: Color): Modifier =
    this then LineFrameElement(frame, drawn, color)

private data class LineFrameElement(val frame: LineFrame, val drawn: DrawnText, val color: Color) :
    ModifierNodeElement<LineFrameNode>() {
    override fun create(): LineFrameNode = LineFrameNode(frame, drawn, color)

    override fun update(node: LineFrameNode) {
        node.frame = frame
        node.drawn = drawn
        node.color = color
    }
}

private class LineFrameNode(var frame: LineFrame, var drawn: DrawnText, var color: Color) :
    Modifier.Node(),
    LayoutModifierNode,
    DrawModifierNode {
    override fun MeasureScope.measure(measurable: Measurable, constraints: Constraints): MeasureResult {
        val text = measurable.measure(constraints.copy(minHeight = 0))
        val baseline = text[FirstBaseline]
        val ascent = (frame.ascent * drawn.scale).roundToInt()
        val lift = if (baseline == AlignmentLine.Unspecified) 0 else ascent - baseline
        val height = frame.total(text.height, drawn.scale)
        val fitted = height.coerceIn(constraints.minHeight, constraints.maxHeight)
        return layout(text.width, fitted) { text.place(0, lift) }
    }

    override fun ContentDrawScope.draw() {
        val text = drawn.rebalanced
        if (text == null) drawContent() else drawText(text, color, Offset(0f, drawn.shift))
    }

    override fun IntrinsicMeasureScope.minIntrinsicHeight(measurable: IntrinsicMeasurable, width: Int): Int =
        frame.total(measurable.minIntrinsicHeight(width))

    override fun IntrinsicMeasureScope.maxIntrinsicHeight(measurable: IntrinsicMeasurable, width: Int): Int =
        frame.total(measurable.maxIntrinsicHeight(width))
}

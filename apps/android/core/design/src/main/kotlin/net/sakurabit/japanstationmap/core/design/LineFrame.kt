package net.sakurabit.japanstationmap.core.design

import androidx.compose.ui.Modifier
import androidx.compose.ui.layout.AlignmentLine
import androidx.compose.ui.layout.FirstBaseline
import androidx.compose.ui.layout.IntrinsicMeasurable
import androidx.compose.ui.layout.IntrinsicMeasureScope
import androidx.compose.ui.layout.Measurable
import androidx.compose.ui.layout.MeasureResult
import androidx.compose.ui.layout.MeasureScope
import androidx.compose.ui.node.LayoutModifierNode
import androidx.compose.ui.node.ModifierNodeElement
import androidx.compose.ui.unit.Constraints
import kotlin.math.ceil
import kotlin.math.roundToInt

data class LineFrame(
    val ascent: Float,
    val height: Float,
    val spacing: Float,
) {
    val pitch: Int get() = (height + spacing).roundToInt()

    fun total(measured: Int): Int {
        if (measured == 0 || pitch == 0) return measured
        val lines = (measured.toFloat() / pitch).roundToInt()
        return ceil(lines * height + (lines - 1) * spacing - ROUNDING_SLACK).toInt()
    }

    companion object {
        const val ROUNDING_SLACK = 0.01f
    }
}

class DrawnSize {
    var scale = 1f

    companion object {
        val whole = DrawnSize()
    }
}

fun Modifier.framed(
    frame: LineFrame,
    drawn: DrawnSize = DrawnSize.whole,
): Modifier = this then LineFrameElement(frame, drawn)

private data class LineFrameElement(
    val frame: LineFrame,
    val drawn: DrawnSize,
) : ModifierNodeElement<LineFrameNode>() {
    override fun create(): LineFrameNode = LineFrameNode(frame, drawn)

    override fun update(node: LineFrameNode) {
        node.frame = frame
        node.drawn = drawn
    }
}

private class LineFrameNode(
    var frame: LineFrame,
    var drawn: DrawnSize,
) : Modifier.Node(),
    LayoutModifierNode {
    override fun MeasureScope.measure(
        measurable: Measurable,
        constraints: Constraints,
    ): MeasureResult {
        val text = measurable.measure(constraints.copy(minHeight = 0))
        val baseline = text[FirstBaseline]
        val ascent = (frame.ascent * drawn.scale).roundToInt()
        val lift = if (baseline == AlignmentLine.Unspecified) 0 else ascent - baseline
        val height = ceil(frame.total(text.height) * drawn.scale - LineFrame.ROUNDING_SLACK).toInt()
        val fitted = height.coerceIn(constraints.minHeight, constraints.maxHeight)
        return layout(text.width, fitted) { text.place(0, lift) }
    }

    override fun IntrinsicMeasureScope.minIntrinsicHeight(
        measurable: IntrinsicMeasurable,
        width: Int,
    ): Int = frame.total(measurable.minIntrinsicHeight(width))

    override fun IntrinsicMeasureScope.maxIntrinsicHeight(
        measurable: IntrinsicMeasurable,
        width: Int,
    ): Int = frame.total(measurable.maxIntrinsicHeight(width))
}

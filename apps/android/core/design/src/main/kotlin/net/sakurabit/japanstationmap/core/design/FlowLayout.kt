package net.sakurabit.japanstationmap.core.design

import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.layout.AlignmentLine
import androidx.compose.ui.layout.FirstBaseline
import androidx.compose.ui.layout.Layout
import androidx.compose.ui.layout.Placeable
import androidx.compose.ui.unit.Constraints
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.constrainHeight
import androidx.compose.ui.unit.constrainWidth

@Composable
fun FlowLayout(
    spacing: Dp,
    modifier: Modifier = Modifier,
    content: @Composable () -> Unit,
) {
    Layout(content, modifier) { measurables, constraints ->
        val gap = spacing.roundToPx()
        val room = Constraints(maxWidth = constraints.maxWidth)
        val rows = arrange(measurables.map { it.measure(room) }, constraints.maxWidth, gap)
        val width = rows.maxOfOrNull { it.width(gap) } ?: 0
        val height = rows.sumOf { it.height } + gap * maxOf(rows.size - 1, 0)
        layout(constraints.constrainWidth(width), constraints.constrainHeight(height)) {
            var top = 0
            for (row in rows) {
                var left = 0
                for (item in row.items) {
                    item.placeRelative(left, top + row.ascent - item.baseline)
                    left += item.width + gap
                }
                top += row.height + gap
            }
        }
    }
}

private class FlowRow(
    val items: List<Placeable>,
) {
    val ascent = items.maxOf { it.baseline }
    val height = ascent + items.maxOf { it.height - it.baseline }

    fun width(gap: Int): Int = items.sumOf { it.width } + gap * (items.size - 1)
}

private val Placeable.baseline: Int
    get() = this[FirstBaseline].takeIf { it != AlignmentLine.Unspecified } ?: height

private fun arrange(
    items: List<Placeable>,
    width: Int,
    gap: Int,
): List<FlowRow> {
    val rows = mutableListOf<List<Placeable>>()
    var current = emptyList<Placeable>()
    for (item in items) {
        val used = current.sumOf { it.width + gap }
        if (current.isNotEmpty() && used + item.width > width) {
            rows += current
            current = emptyList()
        }
        current = current + item
    }
    if (current.isNotEmpty()) rows += current
    return rows.map(::FlowRow)
}

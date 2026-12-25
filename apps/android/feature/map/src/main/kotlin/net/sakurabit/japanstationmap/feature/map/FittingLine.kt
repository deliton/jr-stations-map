package net.sakurabit.japanstationmap.feature.map

import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.layout.FirstBaseline
import androidx.compose.ui.layout.Layout
import androidx.compose.ui.layout.layout
import androidx.compose.ui.unit.Constraints
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.constrainWidth

@Composable
fun LineOrStack(
    gap: Dp,
    modifier: Modifier = Modifier,
    content: @Composable () -> Unit,
) {
    Layout(content, modifier) { measurables, constraints ->
        val space = gap.roundToPx()
        val wished = measurables.sumOf { it.maxIntrinsicWidth(Constraints.Infinity) } + space * (measurables.size - 1)
        val items = measurables.map { it.measure(constraints.copy(minWidth = 0, minHeight = 0)) }
        if (wished <= constraints.maxWidth) {
            val ascent = items.maxOf { it[FirstBaseline] }
            layout(wished, ascent + items.maxOf { it.height - it[FirstBaseline] }) {
                items.fold(0) { left, item ->
                    item.placeRelative(left, ascent - item[FirstBaseline])
                    left + item.width + space
                }
            }
        } else {
            layout(items.maxOf { it.width }, items.sumOf { it.height }) {
                items.fold(0) { top, item ->
                    item.placeRelative(0, top)
                    top + item.height
                }
            }
        }
    }
}

@Composable
fun SqueezedPair(
    gap: Dp,
    modifier: Modifier = Modifier,
    content: @Composable () -> Unit,
) {
    Layout(content, modifier) { measurables, constraints ->
        val space = gap.roundToPx()
        val wishes = measurables.map { it.maxIntrinsicWidth(Constraints.Infinity) }
        val widths = LineRows.squeezed(wishes, constraints.maxWidth - space)
        val items = measurables.zip(widths) { item, width -> item.measure(Constraints(maxWidth = width)) }
        val ascent = items.maxOf { it[FirstBaseline] }
        val height = ascent + items.maxOf { it.height - it[FirstBaseline] }
        layout(constraints.constrainWidth(items.sumOf { it.width } + space), height, mapOf(FirstBaseline to ascent)) {
            items.fold(0) { left, item ->
                item.placeRelative(left, ascent - item[FirstBaseline])
                left + item.width + space
            }
        }
    }
}

object LineRows {
    fun squeezed(
        wishes: List<Int>,
        room: Int,
    ): List<Int> {
        if (wishes.sum() <= room) return wishes
        val shorter = wishes.indices.minBy { wishes[it] }
        val first = minOf(wishes[shorter], room / 2)
        return wishes.indices.map { if (it == shorter) first else maxOf(room - first, 0) }
    }


    fun halves(count: Int): List<IntRange> {
        val first = (count + 1) / 2
        return listOf(0 until first, first until count).filterNot { it.isEmpty() }
    }

    fun width(
        widths: List<Int>,
        gap: Int,
    ): Int = widths.sum() + gap * maxOf(widths.size - 1, 0)

    fun fitting(
        widths: List<Int>,
        gap: Int,
        room: Int,
    ): List<IntRange> = if (width(widths, gap) <= room) listOf(widths.indices) else halves(widths.size)
}

@Composable
fun OneOrTwoRows(
    gap: Dp,
    bleed: Dp,
    modifier: Modifier = Modifier,
    content: @Composable () -> Unit,
) {
    BoxWithConstraints(modifier) {
        val room = constraints.maxWidth
        Box(Modifier.bleeding(bleed).horizontalScroll(rememberScrollState()).padding(horizontal = bleed)) {
            Layout(content) { measurables, _ ->
                val space = gap.roundToPx()
                val items = measurables.map { it.measure(Constraints()) }
                val rows = LineRows.fitting(items.map { it.width }, space, room).map(items::slice)
                val height = rows.sumOf { row -> row.maxOf { it.height } } + space * (rows.size - 1)
                layout(rows.maxOf { row -> LineRows.width(row.map { it.width }, space) }, height) {
                    rows.fold(0) { top, row ->
                        val tallest = row.maxOf { it.height }
                        row.fold(0) { left, item ->
                            item.placeRelative(left, top + (tallest - item.height) / 2)
                            left + item.width + space
                        }
                        top + tallest + space
                    }
                }
            }
        }
    }
}

private fun Modifier.bleeding(edge: Dp): Modifier =
    layout { measurable, constraints ->
        val extra = 2 * edge.roundToPx()
        val placeable = measurable.measure(constraints.copy(minWidth = 0, maxWidth = constraints.maxWidth + extra))
        layout(maxOf(placeable.width - extra, 0), placeable.height) { placeable.place(-extra / 2, 0) }
    }

package net.sakurabit.japanstationmap.core.design

import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.layout.FirstBaseline
import androidx.compose.ui.layout.Layout
import androidx.compose.ui.layout.Measurable
import androidx.compose.ui.layout.Placeable
import androidx.compose.ui.semantics.hideFromAccessibility
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.unit.Constraints
import androidx.compose.ui.unit.Dp
import net.sakurabit.japanstationmap.core.data.LocalizedText

data class NamePairLook(
    val name: JRTextStyle,
    val nameColor: JRColor,
    val other: JRTextStyle,
    val otherColor: JRColor,
    val gap: Dp = Space.pt6,
) {
    companion object {
        val callout =
            NamePairLook(JRTextStyle.CardTitle, JRColor.OnDark, JRTextStyle.JpLabel, JRColor.OnDarkMuted)
        val result =
            NamePairLook(JRTextStyle.ResultName, JRColor.Ink, JRTextStyle.JpResult, JRColor.TextSecondary)
    }
}

@Composable
fun NamePair(
    name: LocalizedText,
    look: NamePairLook,
    modifier: Modifier = Modifier,
    marked: AnnotatedString = AnnotatedString(name.resolved()),
) {
    SharedLine(look.gap, modifier) {
        JRText(marked, look.name, look.nameColor.color, fit = TextFit.oneLine)
        JRText(
            text = name.counterpart(),
            style = look.other,
            color = look.otherColor.color,
            modifier = Modifier.semantics { hideFromAccessibility() },
            fit = TextFit.oneLine,
        )
    }
}

@Composable
private fun SharedLine(
    gap: Dp,
    modifier: Modifier,
    content: @Composable () -> Unit,
) {
    Layout(content, modifier) { measurables, constraints ->
        val space = gap.roundToPx()
        val items = shareLine(measurables, constraints.maxWidth - space)
        val ascent = items.maxOf { it[FirstBaseline] }
        val height = ascent + items.maxOf { it.height - it[FirstBaseline] }
        layout(items.sumOf { it.width } + space, height) {
            var left = 0
            for (item in items) {
                item.placeRelative(left, ascent - item[FirstBaseline])
                left += item.width + space
            }
        }
    }
}

private fun shareLine(
    measurables: List<Measurable>,
    room: Int,
): List<Placeable> {
    val wishes = measurables.map { it.maxIntrinsicWidth(Constraints.Infinity) }
    val shorter = if (wishes[0] <= wishes[1]) 0 else 1
    val first = minOf(wishes[shorter], maxOf(room / 2, room - wishes[1 - shorter]))
    val widths = MutableList(2) { minOf(wishes[it], room - first) }
    widths[shorter] = first
    return measurables.mapIndexed { index, measurable ->
        measurable.measure(Constraints(maxWidth = maxOf(widths[index], 0)))
    }
}

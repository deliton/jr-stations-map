package net.sakurabit.japanstationmap.core.design

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.wrapContentWidth
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp

private const val METRIC_ROOM = 213

private val shrinking = TextFit(maxLines = 1, minScale = 0.6f)

@Composable
private fun <T> PreviewGrid(
    items: List<T>,
    columns: Int,
    gap: Dp,
    cell: @Composable RowScope.(T) -> Unit,
) {
    Column(verticalArrangement = Arrangement.spacedBy(gap)) {
        for (row in items.chunked(columns)) {
            Row(
                horizontalArrangement = Arrangement.spacedBy(Space.pt8),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                for (item in row) cell(item)
                repeat(columns - row.size) { Spacer(Modifier.weight(1f)) }
            }
        }
    }
}

@Composable
internal fun ColorTokensPreview() {
    val colors = JRColor.entries.filterNot { it.token.startsWith("photo-placeholder") }
    PreviewGrid(colors, columns = 3, gap = Space.pt10) { color ->
        Row(
            modifier = Modifier.weight(1f),
            horizontalArrangement = Arrangement.spacedBy(Space.pt6),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            val shape = ContinuousShape(Radius.pt6)
            Box(
                Modifier
                    .size(24.dp)
                    .background(color.color, shape)
                    .innerBorder(1.dp, JRColor.Divider.color, shape),
            )
            JRText(color.token, JRTextStyle.SmallLabel, JRColor.TextLabel.color, fit = shrinking)
        }
    }
}

@Composable
internal fun TypeScalePreview() {
    Column(verticalArrangement = Arrangement.spacedBy(Space.pt10)) {
        for (style in JRTextStyle.entries) {
            Row(horizontalArrangement = Arrangement.spacedBy(Space.pt10)) {
                JRText(
                    text = style.token,
                    style = JRTextStyle.SmallLabel,
                    color = JRColor.TextSecondary.color,
                    modifier = Modifier.width(96.dp).alignByBaseline(),
                )
                JRText(
                    text = if (style.face.isJapanese) "京都駅" else "Kyoto",
                    style = style,
                    color = JRColor.Ink.color,
                    modifier = Modifier.alignByBaseline(),
                    fit = TextFit.oneLine,
                )
            }
        }
    }
}

@Composable
internal fun MetricScalePreview(
    scale: List<Pair<String, Dp>>,
    showsRadius: Boolean = false,
) {
    val accent = JRColor.Accent.color
    val overflows = !showsRadius && scale.maxOf { it.second } * 3 > METRIC_ROOM.dp
    val side = if (overflows) Alignment.CenterHorizontally else Alignment.Start
    Column(
        modifier = Modifier.fillMaxWidth().wrapContentWidth(side, unbounded = true),
        verticalArrangement = Arrangement.spacedBy(Space.pt6),
    ) {
        for ((name, value) in scale) {
            Row(
                horizontalArrangement = Arrangement.spacedBy(Space.pt10),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                JRText(name, JRTextStyle.SmallLabel, JRColor.TextSecondary.color, Modifier.width(120.dp))
                if (showsRadius) {
                    Box(Modifier.size(40.dp).background(accent, ContinuousShape(minOf(value, 20.dp))))
                } else {
                    Box(Modifier.size(value * 3, 10.dp).background(accent))
                }
            }
        }
    }
}

@Composable
internal fun IconSetPreview() {
    PreviewGrid(JRIcons.entries, columns = 6, gap = Space.pt12) { icon ->
        Column(
            modifier = Modifier.weight(1f),
            verticalArrangement = Arrangement.spacedBy(Space.pt4),
            horizontalAlignment = Alignment.CenterHorizontally,
        ) {
            JRIcon(icon, Size.iconLG, JRColor.Ink.color)
            JRText(
                text = icon.token,
                style = JRTextStyle.SmallLabel,
                color = JRColor.TextSecondary.color,
                fit = shrinking.copy(align = TextAlign.Center),
            )
        }
    }
}

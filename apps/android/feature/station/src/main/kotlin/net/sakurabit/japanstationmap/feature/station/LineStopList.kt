package net.sakurabit.japanstationmap.feature.station

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.IntrinsicSize
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.runtime.Composable
import androidx.compose.runtime.Immutable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.drawOutline
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.translate
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import net.sakurabit.japanstationmap.core.data.LineGroupKind
import net.sakurabit.japanstationmap.core.data.LineLayout
import net.sakurabit.japanstationmap.core.data.LineStop
import net.sakurabit.japanstationmap.core.data.LineStopGroup
import net.sakurabit.japanstationmap.core.data.LineSummary
import net.sakurabit.japanstationmap.core.design.ContinuousShape
import net.sakurabit.japanstationmap.core.design.JRText
import net.sakurabit.japanstationmap.core.design.JRTextStyle
import net.sakurabit.japanstationmap.core.design.JRTheme
import net.sakurabit.japanstationmap.core.design.LineColor
import net.sakurabit.japanstationmap.core.design.LocalIsJapanese
import net.sakurabit.japanstationmap.core.design.Radius
import net.sakurabit.japanstationmap.core.design.Space
import net.sakurabit.japanstationmap.core.design.rowClickable

data class LineStopPosition(val isFirst: Boolean, val isLast: Boolean) {
    constructor(index: Int, count: Int) : this(isFirst = index == 0, isLast = index == count - 1)
}

@Immutable
data class LineRailLook(val line: LineSummary, val hasTitles: Boolean, val onOpen: (String) -> Unit) {
    val color: Color get() = LineColor.color(line.colorHex)
}

@Composable
fun LineGroupTitle(group: LineStopGroup, modifier: Modifier = Modifier) {
    JRText(
        text = groupTitle(group.kind).uppercase(),
        style = JRTextStyle.eyebrow,
        color = JRTheme.colors.textSecondary,
        modifier = modifier
            .padding(horizontal = Space.pt4)
            .testTag("line.group.title.${group.id}")
            .semantics { heading() },
    )
}

@Composable
private fun groupTitle(kind: LineGroupKind): String = when (kind) {
    LineGroupKind.Main -> stringResource(R.string.line_main)
    is LineGroupKind.Part -> stringResource(R.string.line_part, kind.number)
    is LineGroupKind.Branch -> kind.junction?.let {
        stringResource(R.string.line_branch_from, it.resolved(LocalIsJapanese.current))
    } ?: stringResource(R.string.line_branch)
}

@Composable
fun LineStopRow(stop: LineStop, position: LineStopPosition, look: LineRailLook, modifier: Modifier = Modifier) {
    val isJapanese = LocalIsJapanese.current
    Row(
        modifier = modifier
            .fillMaxWidth()
            .cardPart(JRTheme.colors.surface, position)
            .testTag("line.stop.${stop.station.id}")
            .rowClickable { look.onOpen(stop.station.id) }
            .height(IntrinsicSize.Min)
            .heightIn(min = 56.dp)
            .padding(horizontal = Space.pt16),
        horizontalArrangement = Arrangement.spacedBy(Space.pt12),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        LineRail(look.color, position)
        Column(
            modifier = Modifier.weight(1f).padding(vertical = Space.pt10),
            verticalArrangement = Arrangement.spacedBy(Space.pt2),
        ) {
            JRText(stop.station.name.resolved(isJapanese), JRTextStyle.resultName, JRTheme.colors.ink)
            JRText(stop.station.name.counterpart(isJapanese), JRTextStyle.jpCaption, JRTheme.colors.textSecondary)
        }
        LineLayout.number(stop.code)?.let { StationNumberMark(it, look.color) }
    }
}

private fun Modifier.cardPart(color: Color, position: LineStopPosition): Modifier = clipToBounds().drawBehind {
    val radius = Radius.pt18.toPx() * 2
    val above = if (position.isFirst) 0f else radius
    val below = if (position.isLast) 0f else radius
    val card = Size(size.width, size.height + above + below)
    translate(top = -above) {
        drawOutline(ContinuousShape(Radius.pt18).createOutline(card, layoutDirection, this), color)
    }
}

@Composable
private fun LineRail(color: Color, position: LineStopPosition) {
    val ground = JRTheme.colors.surface
    val dot = if (position.isFirst || position.isLast) 20.dp else 16.dp
    Canvas(Modifier.width(20.dp).fillMaxHeight().clearAndSetSemantics {}) {
        val stroke = 6.dp.toPx()
        if (!position.isFirst) drawLine(color, Offset(center.x, 0f), center, stroke)
        if (!position.isLast) drawLine(color, center, Offset(center.x, size.height), stroke)
        drawCircle(ground, radius = dot.toPx() / 2)
        drawCircle(color, radius = (dot - 4.dp).toPx() / 2, style = Stroke(4.dp.toPx()))
    }
}

@Composable
private fun StationNumberMark(number: String, color: Color) {
    val shape = ContinuousShape(Radius.pt6)
    Box(
        Modifier
            .background(JRTheme.colors.surface, shape)
            .border(2.dp, color, shape)
            .padding(horizontal = Space.pt6, vertical = Space.pt3),
    ) {
        JRText(number, JRTextStyle.captionStrong.monospacedDigits(), JRTheme.colors.ink)
    }
}

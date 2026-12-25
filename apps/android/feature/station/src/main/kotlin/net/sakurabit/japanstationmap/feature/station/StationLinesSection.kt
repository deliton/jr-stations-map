package net.sakurabit.japanstationmap.feature.station

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.expandVertically
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.shrinkVertically
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.rotate
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.stateDescription
import androidx.compose.ui.unit.dp
import net.sakurabit.japanstationmap.core.data.LocalizedText
import net.sakurabit.japanstationmap.core.design.ContinuousShape
import net.sakurabit.japanstationmap.core.design.JRButton
import net.sakurabit.japanstationmap.core.design.JRButtonKind
import net.sakurabit.japanstationmap.core.design.JRColor
import net.sakurabit.japanstationmap.core.design.JRIcon
import net.sakurabit.japanstationmap.core.design.JRIcons
import net.sakurabit.japanstationmap.core.design.JRText
import net.sakurabit.japanstationmap.core.design.JRTextStyle
import net.sakurabit.japanstationmap.core.design.LineColor
import net.sakurabit.japanstationmap.core.design.Motion
import net.sakurabit.japanstationmap.core.design.PlainButton
import net.sakurabit.japanstationmap.core.design.Radius
import net.sakurabit.japanstationmap.core.design.SectionTitle
import net.sakurabit.japanstationmap.core.design.Size
import net.sakurabit.japanstationmap.core.design.Space
import net.sakurabit.japanstationmap.core.design.dividedFrom
import net.sakurabit.japanstationmap.core.design.reduceMotion
import net.sakurabit.japanstationmap.core.design.resolved

private const val CLOSED_DEGREES = 90f

@Composable
internal fun rememberLineActions(walk: StationWalk, actions: StationActions): StationLineActions {
    val scope = rememberCoroutineScope()
    return remember(walk.page, actions, scope) {
        StationLineActions(
            scope = scope,
            pin = walk.page.pin,
            onDepart = walk.journey::prepare,
            onLeave = { walk.leaveOrOpen(it, actions.onOpenStation) },
            onOpenPage = actions.onOpenLine
        ).apply { isFrontPage = { walk.isFront } }
    }
}

@Composable
internal fun StationLinesSection(state: StationPageState, otherLines: LocalizedText?, actions: StationLineActions) {
    Column(verticalArrangement = Arrangement.spacedBy(Space.pt10)) {
        SectionTitle(stringResource(R.string.station_lines), Modifier.padding(horizontal = Space.pt4))
        Column(Modifier.background(JRColor.Surface.color, ContinuousShape(Radius.pt18))) {
            state.lines.forEach { line ->
                StationLineRow(line, state, actions, Modifier.dividedFrom(line.id != state.lines.last().id))
            }
        }
        if (otherLines != null) {
            JRText(
                text = otherLines.resolved(),
                style = JRTextStyle.Caption,
                color = JRColor.TextSecondary.color,
                modifier = Modifier.padding(horizontal = Space.pt4).testTag("station.otherLines")
            )
        }
    }
}

@Composable
private fun StationLineRow(
    line: StationLineItem,
    state: StationPageState,
    actions: StationLineActions,
    modifier: Modifier = Modifier
) {
    val isOpen = line.id in state.openLines
    val reduceMotion = reduceMotion()
    Column(modifier) {
        StationLineHeader(line, isOpen, onToggle = { state.setOpen(line.id, !isOpen) })
        AnimatedVisibility(
            visible = isOpen,
            enter = fadeIn(Motion.respecting(reduceMotion, Motion.snappy())) +
                expandVertically(
                    Motion.respecting(reduceMotion, Motion.snappy()),
                    expandFrom = Alignment.Bottom,
                    clip = false
                ),
            exit = fadeOut(Motion.respecting(reduceMotion, Motion.snappy())) +
                shrinkVertically(
                    Motion.respecting(reduceMotion, Motion.snappy()),
                    shrinkTowards = Alignment.Bottom,
                    clip = false
                )
        ) {
            StationLineDetail(line, state, actions)
        }
    }
}

@Composable
private fun StationLineHeader(line: StationLineItem, isOpen: Boolean, onToggle: () -> Unit) {
    val name = line.name.resolved()
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .padding(start = Space.pt16, end = Space.pt12)
            .padding(vertical = Space.pt12),
        horizontalArrangement = Arrangement.spacedBy(Space.pt14),
        verticalAlignment = Alignment.CenterVertically
    ) {
        Box(Modifier.size(6.dp, 36.dp).background(line.color, ContinuousShape(Radius.pt3)))
        Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(Space.pt2)) {
            JRText(text = name, style = JRTextStyle.Button, color = JRColor.Ink.color)
            JRText(
                text = directionsText(line.directions),
                style = JRTextStyle.Caption,
                color = JRColor.TextSecondary.color
            )
        }
        LineToggle(line.id, name, isOpen, onToggle)
    }
}

@Composable
private fun LineToggle(id: String, name: String, isOpen: Boolean, onToggle: () -> Unit) {
    val reduceMotion = reduceMotion()
    val turn by animateFloatAsState(
        targetValue = if (isOpen) -CLOSED_DEGREES else CLOSED_DEGREES,
        animationSpec = Motion.respecting(reduceMotion, Motion.snappy()),
        label = "turn"
    )
    val sunken = JRColor.SurfaceSunken.color
    val ground by animateColorAsState(
        targetValue = if (isOpen) sunken else sunken.copy(alpha = 0f),
        animationSpec = Motion.respecting(reduceMotion, Motion.snappy()),
        label = "ground"
    )
    val label = stringResource(R.string.station_line_stops, name)
    val value = stringResource(if (isOpen) R.string.station_expanded else R.string.station_collapsed)
    PlainButton(
        onClick = onToggle,
        modifier = Modifier
            .testTag("station.line.$id.toggle")
            .semantics {
                contentDescription = label
                stateDescription = value
            }
            .size(Size.hit)
    ) {
        Box(Modifier.background(ground, CircleShape), contentAlignment = Alignment.Center) {
            JRIcon(JRIcons.ChevronRight, Size.icon, JRColor.TextLabel.color, Modifier.rotate(turn))
        }
    }
}

@Composable
private fun StationLineDetail(line: StationLineItem, state: StationPageState, actions: StationLineActions) {
    val pageLabel = stringResource(R.string.station_line_page_named, line.name.resolved())
    Column(
        modifier = Modifier.padding(horizontal = Space.pt12).padding(bottom = Space.pt14),
        verticalArrangement = Arrangement.spacedBy(Space.pt10)
    ) {
        if (!line.stretch.isLoop) {
            LineEnds(line.directions)
        }
        LineStretchView(line, state, actions)
        JRButton(
            title = stringResource(R.string.station_line_page),
            icon = JRIcons.Line,
            kind = JRButtonKind.secondary,
            onClick = { if (!state.stretch(line.id).isLeaving) actions.onOpenPage(line.id) },
            modifier = Modifier
                .testTag("station.line.${line.id}.page")
                .semantics { contentDescription = pageLabel }
        )
    }
}

@Composable
private fun LineEnds(directions: LineTowards) {
    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
        val start = directions.start?.resolved()
        val end = directions.end?.resolved()
        LineEnd(
            text = start?.let { stringResource(R.string.station_toward_back, it) }
                ?: stringResource(R.string.station_line_start),
            spoken = start?.let { stringResource(R.string.station_toward, it) },
            modifier = Modifier.weight(1f, fill = false)
        )
        LineEnd(
            text = end?.let { stringResource(R.string.station_toward_forward, it) }
                ?: stringResource(R.string.station_line_end),
            spoken = end?.let { stringResource(R.string.station_toward, it) },
            modifier = Modifier.weight(1f, fill = false)
        )
    }
}

@Composable
private fun LineEnd(text: String, spoken: String?, modifier: Modifier = Modifier) {
    JRText(
        text = text,
        style = JRTextStyle.SmallLabel,
        color = JRColor.TextSecondary.color,
        modifier = modifier.semantics { if (spoken != null) contentDescription = spoken }
    )
}

@Composable
private fun directionsText(directions: LineTowards): String {
    val names = listOfNotNull(directions.start, directions.end).map { it.resolved() }
    return when (names.size) {
        2 -> stringResource(R.string.station_toward_two, names.first(), names.last())
        1 -> stringResource(R.string.station_toward, names.single())
        else -> stringResource(R.string.station_line_loop)
    }
}

val StationLineItem.color: Color get() = LineColor.color(colorHex)

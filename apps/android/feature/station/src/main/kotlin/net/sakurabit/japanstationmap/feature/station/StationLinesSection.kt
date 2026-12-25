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
import androidx.compose.foundation.layout.height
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
import net.sakurabit.japanstationmap.core.design.JRIcon
import net.sakurabit.japanstationmap.core.design.JRIcons
import net.sakurabit.japanstationmap.core.design.JRText
import net.sakurabit.japanstationmap.core.design.JRTextStyle
import net.sakurabit.japanstationmap.core.design.JRTheme
import net.sakurabit.japanstationmap.core.design.LineColor
import net.sakurabit.japanstationmap.core.design.LocalIsJapanese
import net.sakurabit.japanstationmap.core.design.LocalReduceMotion
import net.sakurabit.japanstationmap.core.design.Motion
import net.sakurabit.japanstationmap.core.design.Radius
import net.sakurabit.japanstationmap.core.design.Size
import net.sakurabit.japanstationmap.core.design.Space
import net.sakurabit.japanstationmap.core.design.plainClickable

private const val CLOSED_DEGREES = 90f

@Composable
fun rememberLineActions(walk: StationWalk, actions: StationActions): StationLineActions {
    val scope = rememberCoroutineScope()
    return remember(walk.page, actions, scope) {
        StationLineActions(
            scope = scope,
            pin = walk.page.pin,
            onDepart = walk.journey::prepare,
            onLeave = { walk.leaveOrOpen(it, actions.onOpenStation) },
            onOpenPage = actions.onOpenLine,
        ).apply { isFrontPage = { walk.isFront } }
    }
}

@Composable
fun StationLinesSection(state: StationPageState, otherLines: LocalizedText?, actions: StationLineActions) {
    Column(verticalArrangement = Arrangement.spacedBy(Space.pt10)) {
        SectionHeading(stringResource(R.string.station_lines), Modifier.padding(horizontal = Space.pt4))
        Column(Modifier.background(JRTheme.colors.surface, ContinuousShape(Radius.pt18))) {
            state.lines.forEach { line ->
                StationLineRow(line, state, actions)
                if (line.id != state.lines.last().id) {
                    Box(Modifier.fillMaxWidth().height(1.dp).background(JRTheme.colors.divider))
                }
            }
        }
        if (otherLines != null) {
            JRText(
                text = otherLines.resolved(LocalIsJapanese.current),
                style = JRTextStyle.caption,
                color = JRTheme.colors.textSecondary,
                modifier = Modifier.padding(horizontal = Space.pt4).testTag("station.otherLines"),
            )
        }
    }
}

@Composable
private fun StationLineRow(line: StationLineItem, state: StationPageState, actions: StationLineActions) {
    val isOpen = line.id in state.openLines
    val reduceMotion = LocalReduceMotion.current
    Column {
        StationLineHeader(line, isOpen, onToggle = { state.setOpen(line.id, !isOpen) })
        AnimatedVisibility(
            visible = isOpen,
            enter = fadeIn(Motion.snappy(reduceMotion)) +
                expandVertically(Motion.snappy(reduceMotion), expandFrom = Alignment.Bottom, clip = false),
            exit = fadeOut(Motion.snappy(reduceMotion)) +
                shrinkVertically(Motion.snappy(reduceMotion), shrinkTowards = Alignment.Bottom, clip = false),
        ) {
            StationLineDetail(line, state, actions)
        }
    }
}

@Composable
private fun StationLineHeader(line: StationLineItem, isOpen: Boolean, onToggle: () -> Unit) {
    val name = line.name.resolved(LocalIsJapanese.current)
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .padding(start = Space.pt16, end = Space.pt12)
            .padding(vertical = Space.pt12),
        horizontalArrangement = Arrangement.spacedBy(Space.pt14),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Box(Modifier.size(6.dp, 36.dp).background(line.color, ContinuousShape(Radius.pt3)))
        Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(Space.pt2)) {
            JRText(text = name, style = JRTextStyle.button, color = JRTheme.colors.ink)
            JRText(
                text = directionsText(line.directions),
                style = JRTextStyle.caption,
                color = JRTheme.colors.textSecondary,
            )
        }
        LineToggle(line.id, name, isOpen, onToggle)
    }
}

@Composable
private fun LineToggle(id: String, name: String, isOpen: Boolean, onToggle: () -> Unit) {
    val reduceMotion = LocalReduceMotion.current
    val turn by animateFloatAsState(if (isOpen) -CLOSED_DEGREES else CLOSED_DEGREES, Motion.snappy(reduceMotion))
    val sunken = JRTheme.colors.surfaceSunken
    val ground by animateColorAsState(if (isOpen) sunken else sunken.copy(alpha = 0f), Motion.snappy(reduceMotion))
    val label = stringResource(R.string.station_line_stops, name)
    val value = stringResource(if (isOpen) R.string.station_expanded else R.string.station_collapsed)
    Box(
        modifier = Modifier
            .testTag("station.line.$id.toggle")
            .semantics {
                contentDescription = label
                stateDescription = value
            }
            .size(Size.hit)
            .background(ground, CircleShape)
            .plainClickable(onToggle),
        contentAlignment = Alignment.Center,
    ) {
        JRIcon(JRIcons.ChevronRight, Size.icon, JRTheme.colors.textLabel, Modifier.rotate(turn))
    }
}

@Composable
private fun StationLineDetail(line: StationLineItem, state: StationPageState, actions: StationLineActions) {
    val pageLabel = stringResource(R.string.station_line_page_named, line.name.resolved(LocalIsJapanese.current))
    Column(
        modifier = Modifier.padding(horizontal = Space.pt12).padding(bottom = Space.pt14),
        verticalArrangement = Arrangement.spacedBy(Space.pt10),
    ) {
        if (!line.stretch.isLoop) {
            LineEnds(line.directions)
        }
        LineStretchView(line, state, actions)
        JRButton(
            title = stringResource(R.string.station_line_page),
            icon = JRIcons.Line,
            kind = JRButtonKind.Secondary,
            onClick = { if (!state.stretch(line.id).isLeaving) actions.onOpenPage(line.id) },
            modifier = Modifier
                .testTag("station.line.${line.id}.page")
                .semantics { contentDescription = pageLabel },
        )
    }
}

@Composable
private fun LineEnds(directions: LineTowards) {
    val isJapanese = LocalIsJapanese.current
    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(Space.pt8)) {
        val start = directions.start?.resolved(isJapanese)
        val end = directions.end?.resolved(isJapanese)
        LineEnd(
            text = start?.let { stringResource(R.string.station_toward_back, it) }
                ?: stringResource(R.string.station_line_start),
            spoken = start?.let { stringResource(R.string.station_toward, it) },
            modifier = Modifier.weight(1f, fill = false),
        )
        Box(Modifier.weight(1f))
        LineEnd(
            text = end?.let { stringResource(R.string.station_toward_forward, it) }
                ?: stringResource(R.string.station_line_end),
            spoken = end?.let { stringResource(R.string.station_toward, it) },
            modifier = Modifier.weight(1f, fill = false),
        )
    }
}

@Composable
private fun LineEnd(text: String, spoken: String?, modifier: Modifier) {
    JRText(
        text = text,
        style = JRTextStyle.smallLabel,
        color = JRTheme.colors.textSecondary,
        modifier = modifier.semantics { if (spoken != null) contentDescription = spoken },
    )
}

@Composable
private fun directionsText(directions: LineTowards): String {
    val isJapanese = LocalIsJapanese.current
    val names = listOfNotNull(directions.start, directions.end).map { it.resolved(isJapanese) }
    return when (names.size) {
        2 -> stringResource(R.string.station_toward_two, names.first(), names.last())
        1 -> stringResource(R.string.station_toward, names.single())
        else -> stringResource(R.string.station_line_loop)
    }
}

val StationLineItem.color: Color get() = LineColor.color(colorHex)

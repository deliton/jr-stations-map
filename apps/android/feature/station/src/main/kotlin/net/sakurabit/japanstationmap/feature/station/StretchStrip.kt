package net.sakurabit.japanstationmap.feature.station

import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.runtime.Immutable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.scale
import androidx.compose.ui.layout.Layout
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.Constraints
import androidx.compose.ui.unit.dp
import kotlin.math.ceil
import net.sakurabit.japanstationmap.core.data.LineStop
import net.sakurabit.japanstationmap.core.design.JRColor
import net.sakurabit.japanstationmap.core.design.JRText
import net.sakurabit.japanstationmap.core.design.JRTextStyle
import net.sakurabit.japanstationmap.core.design.Motion
import net.sakurabit.japanstationmap.core.design.Size
import net.sakurabit.japanstationmap.core.design.Space
import net.sakurabit.japanstationmap.core.design.TextFit
import net.sakurabit.japanstationmap.core.design.counterpart
import net.sakurabit.japanstationmap.core.design.reduceMotion
import net.sakurabit.japanstationmap.core.design.resolved

private const val SLOTS = 3
private const val PRESSED_OPACITY = 0.6f
private const val MOVING_SCALE = 0.6f
private const val SMALLEST_NAME = 0.8f
private const val TWO_LINES = "0\n0"

@Immutable
data class StretchLook(val stretch: LineStretch, val color: Color, val landing: FocusRequester)

@Composable
internal fun StretchStrip(
    look: StretchLook,
    motion: StretchMotion,
    onOpen: (Int) -> Unit,
    modifier: Modifier = Modifier
) {
    val window = look.stretch.window
    Layout(
        modifier = modifier.clipToBounds(),
        content = {
            window.forEach { index ->
                key(index) {
                    val isLanding = index == look.stretch.focus
                    val focus = if (isLanding) Modifier.focusRequester(look.landing) else Modifier
                    StretchStopCell(look.stretch.cell(index), look.color, onOpen, focus)
                }
            }
            StretchMarker(look.color, look.stretch.isMoving)
        }
    ) { measurables, constraints ->
        val slot = constraints.maxWidth / SLOTS.toFloat()
        val placeables = measurables.map { it.measure(Constraints.fixedWidth(ceil(slot).toInt())) }
        layout(constraints.maxWidth, placeables.maxOf { it.height }) {
            window.zip(placeables).forEach { (index, placeable) ->
                placeable.placeWithLayer(0, 0) { translationX = slot * (index + 1 - motion.center) }
            }
            placeables.last().placeWithLayer(0, 0) { translationX = slot * (motion.marker + 1 - motion.center) }
        }
    }
}

@Composable
private fun StretchMarker(color: Color, isMoving: Boolean) {
    val size by animateFloatAsState(
        targetValue = if (isMoving) MOVING_SCALE else 1f,
        animationSpec = Motion.respecting(reduceMotion(), Motion.snappy())
    )
    val ground = JRColor.Surface.color
    Canvas(Modifier.fillMaxWidth().height(Size.hit).clearAndSetSemantics {}) {
        scale(size) {
            drawCircle(color, radius = 14.dp.toPx())
            drawCircle(ground, radius = 12.dp.toPx())
            drawCircle(color, radius = 8.dp.toPx())
        }
    }
}

@Composable
private fun StretchStopCell(cell: StretchCell, color: Color, onOpen: (Int) -> Unit, modifier: Modifier = Modifier) {
    val stop = cell.stop
    val hidden = if (cell.isVisible) Modifier else Modifier.clearAndSetSemantics {}
    if (stop == null) {
        JRText(
            text = stringResource(R.string.station_line_end),
            style = JRTextStyle.SmallLabel,
            color = JRColor.TextSecondary.color,
            fit = TextFit.centered,
            modifier = hidden.fillMaxWidth().padding(top = Size.hit)
        )
        return
    }
    val interaction = remember { MutableInteractionSource() }
    val isPressed by interaction.collectIsPressedAsState()
    Column(
        modifier = hidden
            .then(modifier)
            .testTag("station.stop.${stop.station.id}")
            .semantics(mergeDescendants = true) { selected = cell.isSelected }
            .clickable(interaction, indication = null, enabled = cell.isVisible) { onOpen(cell.index) }
            .alpha(if (isPressed && !cell.isSelected) PRESSED_OPACITY else 1f)
    ) {
        StretchTrack(cell, color)
        StretchStopLabel(stop, cell.role)
    }
}

@Composable
private fun StretchTrack(cell: StretchCell, color: Color) {
    val ground = JRColor.Surface.color
    Canvas(Modifier.fillMaxWidth().height(Size.hit)) {
        if (cell.hasLineBefore) drawTrack(color, from = 0f, to = center.x)
        if (cell.hasLineAfter) drawTrack(color, from = center.x, to = size.width)
        drawCircle(ground, radius = 8.dp.toPx())
        drawCircle(color, radius = 6.dp.toPx(), style = Stroke(4.dp.toPx()))
    }
}

private fun DrawScope.drawTrack(color: Color, from: Float, to: Float) {
    drawLine(color, Offset(from, center.y), Offset(to, center.y), strokeWidth = 4.dp.toPx())
}

@Composable
private fun StretchStopLabel(stop: LineStop, role: StretchRole) {
    val name = stop.station.name
    Box(
        modifier = Modifier
            .fillMaxWidth()
            .heightIn(min = 64.dp)
            .padding(horizontal = Space.pt4)
            .padding(bottom = Space.pt6),
        contentAlignment = Alignment.TopCenter
    ) {
        StretchStopText(role, TWO_LINES, " ", Modifier.alpha(0f).clearAndSetSemantics {})
        StretchStopText(role, StopName.short(name.resolved()), StopName.short(name.counterpart()))
    }
}

@Composable
private fun StretchStopText(role: StretchRole, name: String, counterpart: String, modifier: Modifier = Modifier) {
    val isCurrent = role == StretchRole.Current
    Column(
        modifier = modifier.fillMaxWidth(),
        verticalArrangement = Arrangement.spacedBy(Space.pt2),
        horizontalAlignment = Alignment.CenterHorizontally
    ) {
        JRText(
            text = stringResource(role.title).uppercase(),
            style = JRTextStyle.SmallLabel,
            color = JRColor.TextSecondary.color
        )
        JRText(
            text = name,
            style = if (isCurrent) JRTextStyle.CaptionStrong else JRTextStyle.Caption,
            color = if (isCurrent) JRColor.Ink.color else JRColor.TextLabel.color,
            fit = TextFit(maxLines = 2, align = TextAlign.Center, minScale = SMALLEST_NAME)
        )
        JRText(
            text = counterpart,
            style = JRTextStyle.JpCaption,
            color = JRColor.TextSecondary.color,
            fit = TextFit(maxLines = 2, align = TextAlign.Center),
            modifier = Modifier.clearAndSetSemantics {}
        )
    }
}

private val StretchRole.title: Int
    get() = when (this) {
        StretchRole.Previous -> R.string.station_role_previous
        StretchRole.Current -> R.string.station_role_current
        StretchRole.Next -> R.string.station_role_next
    }

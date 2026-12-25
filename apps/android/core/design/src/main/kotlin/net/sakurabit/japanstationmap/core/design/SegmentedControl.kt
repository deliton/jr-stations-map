package net.sakurabit.japanstationmap.core.design

import androidx.annotation.StringRes
import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.FiniteAnimationSpec
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.snap
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.selection.selectableGroup
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextAlign

data class Segment(
    val id: String,
    @param:StringRes val title: Int,
) {
    companion object {
        val overview = Segment("overview", R.string.design_section_overview)
        val history = Segment("history", R.string.design_section_history)
        val explore = Segment("explore", R.string.design_section_explore)
        val stationSections = listOf(overview, history, explore)
    }
}

@Composable
fun SegmentedControl(
    options: List<Segment>,
    selection: String,
    onSelect: (String) -> Unit,
    modifier: Modifier = Modifier,
) {
    val isStill = reduceMotion()
    val index = options.indexOfFirst { it.id == selection }
    val position by animateFloatAsState(maxOf(index, 0).toFloat(), sliding(isStill), label = "segment")
    val highlight = if (index >= 0) JRColor.PrimaryFill.color else Color.Transparent
    Row(
        modifier =
            modifier
                .fillMaxWidth()
                .background(JRColor.SurfaceSunken.color, ContinuousShape(Radius.pt14))
                .padding(Space.pt4)
                .drawBehind { drawHighlight(highlight, position, options.size) }
                .selectableGroup(),
        horizontalArrangement = Arrangement.spacedBy(Space.pt6),
    ) {
        for (option in options) {
            SegmentButton(option, option.id == selection, { onSelect(option.id) }, Modifier.weight(1f))
        }
    }
}

private fun <T> sliding(isStill: Boolean): FiniteAnimationSpec<T> = if (isStill) snap() else Motion.slide()

private fun DrawScope.drawHighlight(
    color: Color,
    position: Float,
    count: Int,
) {
    val gap = Space.pt6.toPx()
    val width = (size.width - gap * (count - 1)) / count
    val start = position * (width + gap)
    val box = Rect(start, 0f, start + width, size.height)
    drawPath(continuousPath(box, CornerRadii(Radius.pt11.toPx())), color)
}

@Composable
private fun SegmentButton(
    option: Segment,
    isActive: Boolean,
    onClick: () -> Unit,
    modifier: Modifier,
) {
    val target = if (isActive) JRColor.OnPrimary.color else JRColor.TextLabel.color
    val color by animateColorAsState(target, sliding(reduceMotion()), label = "segment")
    PlainButton(
        onClick = onClick,
        modifier = modifier.testTag("segment.${option.id}").semantics { selected = isActive },
        role = Role.Tab,
    ) {
        Box(Modifier.heightIn(min = Size.hit), contentAlignment = Alignment.Center) {
            JRText(
                text = stringResource(option.title),
                style = JRTextStyle.Segment,
                color = color,
                fit = TextFit(maxLines = 1, align = TextAlign.Center, minScale = 0.6f),
            )
        }
    }
}

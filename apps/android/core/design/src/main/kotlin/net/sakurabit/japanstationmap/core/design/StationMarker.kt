package net.sakurabit.japanstationmap.core.design

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import net.sakurabit.japanstationmap.core.data.LocalizedText

object StationDotFrame {
    const val DIAMETER = 23.0
    const val RING = 4.0
    val interchange = JRColor.InkSurface
}

@Composable
fun StationDot(
    color: Color,
    modifier: Modifier = Modifier,
    diameter: Dp = Size.stationDot,
) {
    val ring = StationDotFrame.RING.dp * (diameter / Size.stationDot)
    Box(
        modifier
            .size(diameter)
            .background(JRColor.OnColored.color, CircleShape)
            .innerBorder(ring, color, CircleShape),
    )
}

@Composable
fun StationDotLabel(
    line: RailLine,
    name: LocalizedText,
    modifier: Modifier = Modifier,
) {
    Row(
        modifier = modifier.semantics(mergeDescendants = true) {},
        horizontalArrangement = Arrangement.spacedBy(Space.pt8),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        StationDot(line.color)
        JRText(name.resolved(), JRTextStyle.SmallLabel, JRColor.MapLabel.color)
    }
}

object InterchangeHubFrame {
    const val DIAMETER = 54.0
    const val RING = 4.25
    const val ICON = 24.0
    private const val FULL_TURN = 360f
    private const val TOP = -90f

    fun ringColors(lines: List<RailLine>): List<Color> {
        val colors = lines.map { if (it.isShinkansen) Color.White else it.color }.distinct()
        return colors.ifEmpty { listOf(LineColor.fallback) }
    }

    fun sectors(lines: List<RailLine>): List<RingSector> {
        val colors = ringColors(lines)
        val sweep = FULL_TURN / colors.size
        return colors.mapIndexed { index, color -> RingSector(color, TOP + sweep * index, sweep) }
    }
}

data class RingSector(
    val color: Color,
    val start: Float,
    val sweep: Float,
)

@Composable
fun InterchangeHub(
    lines: List<RailLine>,
    modifier: Modifier = Modifier,
) {
    val label = stringResource(R.string.design_interchange, joinedNames(lines.map { it.name.resolved() }))
    val sectors = InterchangeHubFrame.sectors(lines)
    Box(
        modifier =
            modifier
                .clearAndSetSemantics { contentDescription = label }
                .size(Size.hub)
                .jrShadow(JRShadow.hub, CircleShape)
                .drawBehind { for (sector in sectors) drawArc(sector.color, sector.start, sector.sweep, true) }
                .padding(InterchangeHubFrame.RING.dp)
                .jrShadow(JRShadow.hub, CircleShape)
                .background(JRColor.InkSurface.color, CircleShape)
                .ringShadow(JRShadow.hub, 2.5.dp)
                .innerBorder(2.5.dp, JRColor.OnColored.color, CircleShape),
        contentAlignment = Alignment.Center,
    ) {
        JRIcon(JRIcons.Train, InterchangeHubFrame.ICON.dp, JRColor.OnDark.color)
    }
}

object StationHubLabelFrame {
    const val HEIGHT = 20.0
    const val LONGEST = 34
    private const val JAPANESE_CHARACTER = 11.0
    private const val ENGLISH_CHARACTER = 6.5
    private const val SIDES = 15.0

    fun width(name: LocalizedText): Double {
        val japanese = name.japanese.length * JAPANESE_CHARACTER
        val english = name.english.length * ENGLISH_CHARACTER
        return (if (showsBoth(name)) japanese + english else maxOf(japanese, english)) + SIDES
    }

    fun showsBoth(name: LocalizedText): Boolean = name.japanese.length + name.english.length <= LONGEST
}

@Composable
fun StationHubLabel(
    name: LocalizedText,
    modifier: Modifier = Modifier,
) {
    val shape = ContinuousShape(Radius.pt6)
    val white = JRColor.OnColored.color
    Row(
        modifier =
            modifier
                .semantics(mergeDescendants = true) {}
                .background(JRColor.InkSurface.color.copy(alpha = 0.9f), shape)
                .innerBorder(1.dp, white, shape)
                .height(StationHubLabelFrame.HEIGHT.dp)
                .padding(horizontal = Space.pt6),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Row(horizontalArrangement = Arrangement.spacedBy(Space.pt3)) {
            JRText(name.resolved(), JRTextStyle.SmallLabel, white, Modifier.alignByBaseline(), TextFit.fixed)
            if (StationHubLabelFrame.showsBoth(name)) {
                JRText(name.counterpart(), JRTextStyle.JpLabel, white, Modifier.alignByBaseline(), TextFit.fixed)
            }
        }
    }
}

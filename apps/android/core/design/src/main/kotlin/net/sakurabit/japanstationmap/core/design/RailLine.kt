package net.sakurabit.japanstationmap.core.design

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import net.sakurabit.japanstationmap.core.data.LineKind
import net.sakurabit.japanstationmap.core.data.LineSummary
import net.sakurabit.japanstationmap.core.data.LocalizedText

data class RailLine(
    val name: LocalizedText,
    val color: Color,
    val isShinkansen: Boolean,
    val badge: LineSwatch,
) {
    val id: String get() = name.japanese

    companion object {
        fun of(
            name: LocalizedText,
            hex: String?,
            isShinkansen: Boolean = false,
        ): RailLine = RailLine(name, LineColor.color(hex), isShinkansen, LineColor.swatch(hex))

        fun of(line: LineSummary): RailLine =
            of(line.name, line.colorHex, isShinkansen = line.kind == LineKind.Shinkansen)

        fun chips(lines: List<LineSummary>): List<RailLine> = lines.map { of(it) }.distinctBy { it.id }
    }
}

@Composable
fun LineBadge(
    line: RailLine,
    modifier: Modifier = Modifier,
) {
    if (line.isShinkansen) {
        ShinkansenBadge(line.name.resolved(), modifier)
    } else {
        JRText(
            text = line.name.resolved(),
            style = JRTextStyle.Label,
            color = line.badge.label.color,
            modifier =
                modifier
                    .background(line.badge.fill.color, ContinuousShape(Radius.pt8))
                    .padding(vertical = Space.pt5, horizontal = Space.pt10),
        )
    }
}

@Composable
fun LineBadgeGroup(
    lines: List<RailLine>,
    modifier: Modifier = Modifier,
) {
    FlowLayout(Space.pt6, modifier.semantics(mergeDescendants = true) {}) {
        for (line in lines) LineBadge(line)
    }
}

@Composable
fun LineBar(
    line: RailLine,
    modifier: Modifier = Modifier,
) {
    Box(modifier.size(6.dp, 36.dp).background(line.color, ContinuousShape(Radius.pt3)))
}

@Composable
fun LineChip(
    line: RailLine,
    modifier: Modifier = Modifier,
) {
    val shape = ContinuousShape(Radius.pt3)
    val isOutlined = line.isShinkansen && isDarkMode()
    val outline = JRColor.ChromeBorder.color
    Box(
        modifier
            .size(14.dp, 6.dp)
            .background(line.color, shape)
            .then(if (isOutlined) Modifier.innerBorder(1.dp, outline, shape) else Modifier),
    )
}

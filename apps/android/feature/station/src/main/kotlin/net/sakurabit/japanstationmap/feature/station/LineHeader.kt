package net.sakurabit.japanstationmap.feature.station

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.pluralStringResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import net.sakurabit.japanstationmap.core.data.LineLayout
import net.sakurabit.japanstationmap.core.data.LineProfile
import net.sakurabit.japanstationmap.core.data.LineSummary
import net.sakurabit.japanstationmap.core.data.LocalizedText
import net.sakurabit.japanstationmap.core.design.ContinuousShape
import net.sakurabit.japanstationmap.core.design.JRColor
import net.sakurabit.japanstationmap.core.design.JRIcon
import net.sakurabit.japanstationmap.core.design.JRIcons
import net.sakurabit.japanstationmap.core.design.JRText
import net.sakurabit.japanstationmap.core.design.JRTextStyle
import net.sakurabit.japanstationmap.core.design.LineBar
import net.sakurabit.japanstationmap.core.design.LineColor
import net.sakurabit.japanstationmap.core.design.Radius
import net.sakurabit.japanstationmap.core.design.RailLine
import net.sakurabit.japanstationmap.core.design.SearchRowButton
import net.sakurabit.japanstationmap.core.design.SectionTitle
import net.sakurabit.japanstationmap.core.design.Size
import net.sakurabit.japanstationmap.core.design.Space
import net.sakurabit.japanstationmap.core.design.TextFit
import net.sakurabit.japanstationmap.core.design.counterpart
import net.sakurabit.japanstationmap.core.design.resolved

private const val SMALLEST_SYMBOL = 0.6f

@Composable
internal fun LineHeader(profile: LineProfile, modifier: Modifier = Modifier) {
    Column(modifier.fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(Space.pt8)) {
        Row(
            horizontalArrangement = Arrangement.spacedBy(Space.pt12),
            verticalAlignment = Alignment.CenterVertically
        ) {
            LineSymbolMark(profile.symbol, LineColor.color(profile.line.colorHex))
            LineNames(profile.line.name)
        }
        JRText(
            text = profile.line.direction.resolved(),
            style = JRTextStyle.CardTitle,
            color = JRColor.Ink.color
        )
        LineMeta(LineLayout.stationCount(profile), profile.line.operatorName.resolved())
    }
}

@Composable
private fun LineNames(name: LocalizedText) {
    Column(verticalArrangement = Arrangement.spacedBy(Space.pt2)) {
        JRText(
            text = name.resolved(),
            style = JRTextStyle.TitlePage,
            color = JRColor.Ink.color,
            modifier = Modifier.semantics { heading() }
        )
        JRText(
            text = name.counterpart(),
            style = JRTextStyle.JpEyebrow,
            color = JRColor.TextSecondary.color,
            modifier = Modifier.clearAndSetSemantics {}
        )
    }
}

@Composable
private fun LineMeta(count: Int, operatorName: String) {
    Row(
        modifier = Modifier.semantics(mergeDescendants = true) {},
        horizontalArrangement = Arrangement.spacedBy(Space.pt6)
    ) {
        val color = JRColor.TextLabel.color
        JRText(pluralStringResource(R.plurals.line_station_count, count, count), JRTextStyle.Subtitle, color)
        JRText("·", JRTextStyle.Subtitle, color, Modifier.clearAndSetSemantics {})
        JRText(operatorName, JRTextStyle.Subtitle, color)
    }
}

@Composable
private fun LineSymbolMark(symbol: String?, color: Color) {
    val shape = ContinuousShape(Radius.pt12)
    val look = if (symbol == null) {
        Modifier.background(color, shape)
    } else {
        Modifier.background(JRColor.Surface.color, shape).border(5.dp, color, shape)
    }
    Box(Modifier.size(48.dp).then(look).clearAndSetSemantics {}, contentAlignment = Alignment.Center) {
        if (symbol == null) {
            JRIcon(JRIcons.Line, Size.icon, JRColor.OnColored.color)
        } else {
            JRText(
                text = symbol,
                style = JRTextStyle.Heading,
                color = JRColor.Ink.color,
                modifier = Modifier.padding(Space.pt4),
                fit = TextFit(maxLines = 1, minScale = SMALLEST_SYMBOL)
            )
        }
    }
}

data class LineRelation(val line: LineSummary, val detail: LocalizedText, val identifier: String)

data class LineRelations(val isPopularName: Boolean, val rows: List<LineRelation>) {
    companion object {
        fun exist(profile: LineProfile): Boolean = of(profile).rows.isNotEmpty()

        fun of(profile: LineProfile): LineRelations {
            val isPopularName = profile.isPopularName && profile.sections.isNotEmpty()
            val rows = if (isPopularName) sections(profile) else stretches(profile)
            return LineRelations(isPopularName, rows)
        }

        fun span(start: LocalizedText, end: LocalizedText): LocalizedText =
            LocalizedText("${start.japanese} → ${end.japanese}", "${start.english} → ${end.english}")

        private fun sections(profile: LineProfile) = profile.sections.map {
            LineRelation(it.line, span(it.start, it.end), "line.section.${it.sequence}")
        }

        private fun stretches(profile: LineProfile) = LineLayout.stretches(profile).map {
            LineRelation(it.line, span(it.start.name, it.end.name), "line.stretch.${it.line.id}")
        }
    }
}

@Composable
internal fun LineRelationsCard(relations: LineRelations, onOpen: (String) -> Unit, modifier: Modifier = Modifier) {
    val title = if (relations.isPopularName) R.string.line_official else R.string.line_popular
    Column(modifier, verticalArrangement = Arrangement.spacedBy(Space.pt8)) {
        SectionTitle(stringResource(title), Modifier.padding(horizontal = Space.pt4))
        Column(
            Modifier
                .background(JRColor.Surface.color, ContinuousShape(Radius.pt18))
                .padding(vertical = Space.pt4)
        ) {
            relations.rows.forEach { LineLinkRow(it, onOpen) }
        }
    }
}

@Composable
private fun LineLinkRow(relation: LineRelation, onOpen: (String) -> Unit) {
    SearchRowButton(
        onClick = { onOpen(relation.line.id) },
        modifier = Modifier.fillMaxWidth().testTag(relation.identifier)
    ) {
        Row(
            modifier = Modifier.padding(horizontal = Space.pt16, vertical = Space.pt10),
            horizontalArrangement = Arrangement.spacedBy(Space.pt12),
            verticalAlignment = Alignment.CenterVertically
        ) {
            LineBar(RailLine.of(relation.line))
            Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(Space.pt2)) {
                JRText(relation.line.name.resolved(), JRTextStyle.ResultName, JRColor.Ink.color)
                JRText(relation.detail.resolved(), JRTextStyle.Meta, JRColor.TextSecondary.color)
            }
            JRIcon(JRIcons.ChevronRight, Size.iconSM, JRColor.TextMuted.color)
        }
    }
}

package net.sakurabit.japanstationmap.feature.places

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.layout.Layout
import androidx.compose.ui.layout.Measurable
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.Constraints
import net.sakurabit.japanstationmap.core.data.PlaceDetail
import net.sakurabit.japanstationmap.core.design.JRButton
import net.sakurabit.japanstationmap.core.design.JRButtonKind
import net.sakurabit.japanstationmap.core.design.JRColor
import net.sakurabit.japanstationmap.core.design.JRIcon
import net.sakurabit.japanstationmap.core.design.JRIcons
import net.sakurabit.japanstationmap.core.design.JRText
import net.sakurabit.japanstationmap.core.design.JRTextStyle
import net.sakurabit.japanstationmap.core.design.KeyValueList
import net.sakurabit.japanstationmap.core.design.LineBar
import net.sakurabit.japanstationmap.core.design.PlainButton
import net.sakurabit.japanstationmap.core.design.RailLine
import net.sakurabit.japanstationmap.core.design.SectionTitle
import net.sakurabit.japanstationmap.core.design.Size
import net.sakurabit.japanstationmap.core.design.Space
import net.sakurabit.japanstationmap.core.design.TextCard
import net.sakurabit.japanstationmap.core.design.cardSurface
import net.sakurabit.japanstationmap.core.design.counterpart
import net.sakurabit.japanstationmap.core.design.resolved

@Composable
fun PlaceSection(title: String, id: String, modifier: Modifier = Modifier, content: @Composable () -> Unit) {
    Column(modifier.testTag("place.$id"), verticalArrangement = Arrangement.spacedBy(Space.pt10)) {
        SectionTitle(title, Modifier.padding(horizontal = Space.pt4))
        content()
    }
}

@Composable
fun PlaceActions(website: String?, onOpenMaps: () -> Unit, onOpenWebsite: () -> Unit, modifier: Modifier = Modifier) {
    SideBySideOrStacked(modifier) {
        JRButton(
            title = stringResource(R.string.place_open_in_google_maps),
            onClick = onOpenMaps,
            modifier = Modifier.testTag("place.maps"),
            icon = JRIcons.Pin
        )
        if (website != null) {
            val title = stringResource(R.string.place_official_website)
            JRButton(
                title = title,
                onClick = onOpenWebsite,
                modifier = Modifier.testTag("place.website").semantics { contentDescription = "$title, $website" },
                kind = JRButtonKind.secondary,
                icon = JRIcons.ArrowRight
            )
        }
    }
}

@Composable
private fun SideBySideOrStacked(modifier: Modifier = Modifier, content: @Composable () -> Unit) {
    Layout(content, modifier) { items, constraints ->
        val gap = Space.pt10.roundToPx()
        val width = constraints.maxWidth
        val isRow = fits(items, width, gap)
        val each = if (isRow) (width - gap * (items.size - 1)) / items.size else width
        val placed = items.map { it.measure(Constraints(minWidth = each, maxWidth = each)) }
        val height = if (isRow) placed.maxOf { it.height } else placed.sumOf { it.height } + gap * (placed.size - 1)
        layout(width, height) {
            var start = 0
            for (item in placed) {
                if (isRow) item.placeRelative(start, 0) else item.placeRelative(0, start)
                start += gap + if (isRow) item.width else item.height
            }
        }
    }
}

private fun fits(items: List<Measurable>, width: Int, gap: Int): Boolean =
    items.sumOf { it.maxIntrinsicWidth(Constraints.Infinity) } + gap * (items.size - 1) <= width

@Composable
fun PlaceGoodToKnow(content: PlaceContent, modifier: Modifier = Modifier) {
    val rows = PlaceFacts.goodToKnow(content)
    if (rows.isEmpty()) return
    PlaceSection(stringResource(R.string.place_good_to_know), "goodToKnow", modifier) { KeyValueList(rows) }
}

@Composable
fun PlaceStory(place: PlaceDetail, modifier: Modifier = Modifier) {
    val history = place.history
    val summary = place.summary
    if (history != null) {
        PlaceSection(stringResource(R.string.place_history), "history", modifier) {
            TextCard(PlaceFacts.paragraphs(history))
        }
    } else if (summary != null) {
        PlaceSection(stringResource(R.string.place_overview), "summary", modifier) { TextCard(listOf(summary)) }
    }
}

@Composable
fun PlaceStationsSection(
    stations: List<PlaceStationItem>,
    onOpenStation: (String) -> Unit,
    modifier: Modifier = Modifier
) {
    if (stations.isEmpty()) return
    PlaceSection(stringResource(R.string.place_nearest_station), "stations", modifier) {
        Column(verticalArrangement = Arrangement.spacedBy(Space.pt8)) {
            for (item in stations) PlaceStationRow(item, onOpenStation)
        }
    }
}

@Composable
private fun PlaceStationRow(item: PlaceStationItem, onOpenStation: (String) -> Unit) {
    PlainButton(
        onClick = { onOpenStation(item.id) },
        modifier = Modifier.fillMaxWidth().testTag("place.station.${item.id}")
    ) {
        Row(
            modifier = Modifier.cardSurface().padding(vertical = Space.pt14, horizontal = Space.pt16),
            horizontalArrangement = Arrangement.spacedBy(Space.pt14),
            verticalAlignment = Alignment.CenterVertically
        ) {
            StationLineBar(item)
            PlaceStationText(item, Modifier.weight(1f))
            JRIcon(JRIcons.ChevronRight, Size.iconMD, JRColor.Ink.color)
        }
    }
}

@Composable
private fun StationLineBar(item: PlaceStationItem) {
    val line = item.lines.firstOrNull()?.let { RailLine.of(it) }
        ?: RailLine.of(item.link.station.name, hex = null).copy(color = JRColor.LineKyoto.color)
    Box { LineBar(line) }
}

@Composable
private fun PlaceStationText(item: PlaceStationItem, modifier: Modifier = Modifier) {
    val name = item.link.station.name
    Column(modifier, verticalArrangement = Arrangement.spacedBy(Space.pt2)) {
        StationNames(name)
        JRText(
            text = PlaceFacts.approach(item.link, PlaceFacts.lineSummary(item.lines)).resolved(),
            style = JRTextStyle.Caption,
            color = JRColor.TextSecondary.color
        )
    }
}

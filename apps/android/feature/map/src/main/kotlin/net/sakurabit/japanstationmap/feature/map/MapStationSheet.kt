package net.sakurabit.japanstationmap.feature.map

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.hideFromAccessibility
import androidx.compose.ui.semantics.semantics
import net.sakurabit.japanstationmap.core.data.LocalizedText
import net.sakurabit.japanstationmap.core.design.BottomSheet
import net.sakurabit.japanstationmap.core.design.Eyebrow
import net.sakurabit.japanstationmap.core.design.JRButton
import net.sakurabit.japanstationmap.core.design.JRButtonKind
import net.sakurabit.japanstationmap.core.design.JRColor
import net.sakurabit.japanstationmap.core.design.JRText
import net.sakurabit.japanstationmap.core.design.JRTextStyle
import net.sakurabit.japanstationmap.core.design.LineBadge
import net.sakurabit.japanstationmap.core.design.RailLine
import net.sakurabit.japanstationmap.core.design.SheetHandle
import net.sakurabit.japanstationmap.core.design.Space
import net.sakurabit.japanstationmap.core.design.TextFit
import net.sakurabit.japanstationmap.core.design.TripSummary
import net.sakurabit.japanstationmap.core.design.counterpart
import net.sakurabit.japanstationmap.core.design.isAccessibilitySize
import net.sakurabit.japanstationmap.core.design.resolved
import net.sakurabit.japanstationmap.core.location.StationTrip

sealed interface MapRoute {
    data class Station(
        val id: String,
    ) : MapRoute

    data class Nearby(
        val id: String,
    ) : MapRoute

    data class Place(
        val id: String,
    ) : MapRoute
}

data class StationSheetState(
    val selection: MapSelection,
    val trip: StationTrip? = null,
    val isNearest: Boolean = false,
)

@Composable
fun MapStationSheet(
    state: StationSheetState,
    onOpen: (MapRoute) -> Unit,
    modifier: Modifier = Modifier,
    onDeselect: (() -> Unit)? = null,
) {
    val label = stringResource(R.string.map_deselect)
    BottomSheet(
        modifier = modifier.testTag("map.sheet"),
        handle = onDeselect?.let { SheetHandle(label, "map.sheet.deselect", it) },
    ) {
        val lines = state.selection.detail.lines
        SheetHeader(state)
        if (lines.isNotEmpty()) {
            StationSheetLines(RailLine.chips(lines.map { it.line }), Modifier.testTag("map.sheet.lines"))
        }
        SheetButtons(state.selection, onOpen)
    }
}

@Composable
private fun SheetHeader(state: StationSheetState) {
    if (isAccessibilitySize()) {
        Column(verticalArrangement = Arrangement.spacedBy(Space.pt8)) {
            SheetTitle(state, Modifier.fillMaxWidth())
            SheetTrip(state.trip, Alignment.Start)
        }
    } else {
        Row(horizontalArrangement = Arrangement.spacedBy(Space.pt12), verticalAlignment = Alignment.Top) {
            SheetTitle(state, Modifier.weight(1f))
            SheetTrip(state.trip, Alignment.End)
        }
    }
}

@Composable
private fun SheetTrip(
    trip: StationTrip?,
    alignment: Alignment.Horizontal,
) {
    if (trip == null) return
    TripSummary(
        distance = trip.distance,
        walkMinutes = trip.walkMinutes,
        modifier = Modifier.padding(top = Space.pt4).testTag("map.sheet.trip"),
        alignment = alignment,
    )
}

@Composable
private fun SheetTitle(
    state: StationSheetState,
    modifier: Modifier,
) {
    val station = state.selection.detail.summary
    val city = station.city
    Column(modifier, verticalArrangement = Arrangement.spacedBy(Space.pt4)) {
        if (state.isNearest) {
            Eyebrow(
                text = stringResource(R.string.map_nearest_station),
                color = JRColor.TextSecondary.color,
                modifier = Modifier.testTag("map.sheet.nearest"),
            )
        } else if (city != null) {
            Eyebrow(city.resolved(), JRColor.TextSecondary.color)
        }
        SheetNames(station.name)
    }
}

@Composable
private fun SheetNames(name: LocalizedText) {
    val fit = TextFit(maxLines = if (isAccessibilitySize()) 2 else 1, minScale = SheetFrame.SMALLEST_NAME)
    LineOrStack(Space.pt10) {
        JRText(
            text = name.resolved(),
            style = JRTextStyle.TitleSheet,
            color = JRColor.Ink.color,
            modifier = Modifier.testTag("map.sheet.name").semantics { heading() },
            fit = fit,
        )
        JRText(
            text = name.counterpart(),
            style = JRTextStyle.JpSheet,
            color = JRColor.Ink.color,
            modifier = Modifier.semantics { hideFromAccessibility() },
            fit = fit,
        )
    }
}

@Composable
private fun SheetButtons(
    selection: MapSelection,
    onOpen: (MapRoute) -> Unit,
) {
    val id = selection.detail.id
    val open = { onOpen(MapRoute.Station(id)) }
    val openNearby = { onOpen(MapRoute.Nearby(id)) }
    if (isAccessibilitySize()) {
        Column(verticalArrangement = Arrangement.spacedBy(Space.pt10)) {
            OpenButton(Modifier.fillMaxWidth(), open)
            if (selection.hasPlaces) NearbyButton(Modifier.fillMaxWidth(), openNearby)
        }
    } else {
        Row(horizontalArrangement = Arrangement.spacedBy(Space.pt10)) {
            OpenButton(Modifier.weight(1f), open)
            if (selection.hasPlaces) NearbyButton(Modifier.weight(1f), openNearby)
        }
    }
}

@Composable
private fun OpenButton(
    modifier: Modifier,
    onClick: () -> Unit,
) {
    JRButton(stringResource(R.string.map_open_station), onClick, modifier.testTag("map.sheet.open"))
}

@Composable
private fun NearbyButton(
    modifier: Modifier,
    onClick: () -> Unit,
) {
    JRButton(
        title = stringResource(R.string.map_whats_nearby),
        onClick = onClick,
        modifier = modifier.testTag("map.sheet.nearby"),
        kind = JRButtonKind.secondary,
    )
}

@Composable
fun StationSheetLines(
    lines: List<RailLine>,
    modifier: Modifier = Modifier,
) {
    Box(modifier) {
        OneOrTwoRows(gap = Space.pt6, bleed = Space.pt20) {
            for (line in lines) LineBadge(line)
        }
    }
}

object SheetFrame {
    const val SMALLEST_NAME = 0.6f
    const val LARGEST_KEPT_FREE = 23f / 17f
}

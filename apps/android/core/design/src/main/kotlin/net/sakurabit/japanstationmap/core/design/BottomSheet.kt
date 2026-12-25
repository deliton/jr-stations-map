package net.sakurabit.japanstationmap.core.design

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.onClick
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import net.sakurabit.japanstationmap.core.data.LocalizedText
import net.sakurabit.japanstationmap.core.data.TravelDistance

data class SheetHandle(
    val label: String,
    val identifier: String,
    val action: () -> Unit,
)

@Composable
fun SheetGrabber(
    handle: SheetHandle?,
    modifier: Modifier = Modifier,
) {
    val action =
        if (handle == null) {
            Modifier
        } else {
            Modifier.testTag(handle.identifier).semantics {
                contentDescription = handle.label
                role = Role.Button
                onClick {
                    handle.action()
                    true
                }
            }
        }
    Box(modifier.fillMaxWidth().then(action), contentAlignment = Alignment.Center) {
        Box(Modifier.size(40.dp, 4.dp).background(JRColor.ControlSubtle.color, CircleShape))
    }
}

@Composable
fun BottomSheet(
    modifier: Modifier = Modifier,
    handle: SheetHandle? = null,
    header: (@Composable ColumnScope.() -> Unit)? = null,
    content: @Composable ColumnScope.() -> Unit,
) {
    Column(
        modifier =
            modifier
                .fillMaxWidth()
                .background(JRColor.Surface.color, ContinuousShape(Radius.pt24, bottomRadius = 0.dp))
                .padding(top = Space.pt10),
        verticalArrangement = Arrangement.spacedBy(Space.pt14),
    ) {
        Column(
            modifier = Modifier.padding(horizontal = Space.pt20),
            verticalArrangement = Arrangement.spacedBy(Space.pt14),
        ) {
            SheetGrabber(handle)
            header?.invoke(this)
        }
        SheetScroll(Modifier.weight(1f, fill = false)) {
            Column(
                modifier =
                    Modifier
                        .fillMaxWidth()
                        .padding(start = Space.pt20, end = Space.pt20, bottom = Space.pt28),
                verticalArrangement = Arrangement.spacedBy(Space.pt14),
                content = content,
            )
        }
    }
}

@Composable
fun TripSummary(
    distance: TravelDistance,
    walkMinutes: Int?,
    modifier: Modifier = Modifier,
    alignment: Alignment.Horizontal = Alignment.End,
) {
    Column(modifier.semantics(mergeDescendants = true) {}, horizontalAlignment = alignment) {
        JRText(distance.text(), JRTextStyle.Heading, JRColor.Ink.color)
        if (walkMinutes != null) {
            JRText(
                text = stringResource(R.string.design_walk_minutes, walkMinutes),
                style = JRTextStyle.Caption,
                color = JRColor.TextSecondary.color,
            )
        }
    }
}

data class NearestStation(
    val name: LocalizedText,
    val distance: TravelDistance,
    val walkMinutes: Int,
    val lines: List<RailLine>,
)

@Composable
fun NearestStationSheet(
    station: NearestStation,
    onOpen: () -> Unit,
    onNearby: () -> Unit,
    modifier: Modifier = Modifier,
) {
    BottomSheet(modifier) {
        Row(
            horizontalArrangement = Arrangement.spacedBy(Space.pt12),
            verticalAlignment = Alignment.Bottom,
        ) {
            NearestStationTitle(station.name, Modifier.weight(1f).padding(end = Space.pt12))
            TripSummary(station.distance, station.walkMinutes)
        }
        LineBadgeGroup(station.lines)
        Row(horizontalArrangement = Arrangement.spacedBy(Space.pt10)) {
            JRButton(stringResource(R.string.design_open_station), onOpen, Modifier.weight(1f))
            JRButton(
                title = stringResource(R.string.design_whats_nearby),
                onClick = onNearby,
                modifier = Modifier.weight(1f),
                kind = JRButtonKind.secondary,
            )
        }
    }
}

@Composable
private fun NearestStationTitle(
    name: LocalizedText,
    modifier: Modifier,
) {
    Column(modifier, verticalArrangement = Arrangement.spacedBy(Space.pt4)) {
        Eyebrow(stringResource(R.string.design_nearest_station), JRColor.TextSecondary.color)
        Row(horizontalArrangement = Arrangement.spacedBy(Space.pt10)) {
            JRText(
                text = name.resolved(),
                style = JRTextStyle.TitleSheet,
                color = JRColor.Ink.color,
                modifier = Modifier.alignByBaseline().semantics { heading() },
            )
            JRText(name.counterpart(), JRTextStyle.JpSheet, JRColor.Ink.color, Modifier.alignByBaseline())
        }
    }
}

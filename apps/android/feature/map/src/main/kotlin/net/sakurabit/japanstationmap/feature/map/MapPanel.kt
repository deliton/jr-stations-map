package net.sakurabit.japanstationmap.feature.map

import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.SizeTransform
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import net.sakurabit.japanstationmap.core.design.JRIconButton
import net.sakurabit.japanstationmap.core.design.JRIconButtonKind
import net.sakurabit.japanstationmap.core.design.JRIcons
import net.sakurabit.japanstationmap.core.design.Motion
import net.sakurabit.japanstationmap.core.design.Space
import net.sakurabit.japanstationmap.core.design.Transitions
import net.sakurabit.japanstationmap.core.design.reduceMotion
import net.sakurabit.japanstationmap.core.location.LocationAccess
import net.sakurabit.japanstationmap.core.location.StationTrip

private enum class PanelPage {
    Bare,
    Station,
    Area,
}

@Composable
fun MapPanel(
    scene: MapScene,
    room: SheetRoom,
    onOpen: (MapRoute) -> Unit,
    onLocate: () -> Unit,
    modifier: Modifier = Modifier,
) {
    val picker = scene.picker
    val selection = picker.selection
    val page =
        when {
            selection == null -> PanelPage.Bare
            picker.showsArea && selection.fact != null -> PanelPage.Area
            else -> PanelPage.Station
        }
    val isStill = reduceMotion()
    Column(modifier.fillMaxWidth(), horizontalAlignment = Alignment.End) {
        scene.location?.let { LocateButton(it.access, onLocate) }
        AnimatedContent(
            targetState = page to picker.dismissals,
            contentAlignment = Alignment.BottomCenter,
            transitionSpec = {
                val rise = Transitions.rise(!isStill)
                rise.enter togetherWith rise.exit using
                    SizeTransform(clip = false) { _, _ -> Motion.respecting(isStill, Motion.snappy()) }
            },
            label = "panel",
        ) { (shown, _) ->
            when (shown) {
                PanelPage.Bare -> Box(Modifier.fillMaxWidth().height(0.dp))
                PanelPage.Station -> StationPanel(scene, room, onOpen)
                PanelPage.Area -> AreaPanel(scene, room)
            }
        }
    }
}

@Composable
private fun LocateButton(
    access: LocationAccess,
    onLocate: () -> Unit,
) {
    val label = if (access == LocationAccess.Allowed) R.string.map_recenter else R.string.map_use_location
    JRIconButton(
        icon = JRIcons.Navigate,
        label = stringResource(label),
        kind = JRIconButtonKind.fab,
        onClick = onLocate,
        modifier = Modifier.padding(Space.pt16).testTag("map.locate"),
    )
}

@Composable
private fun StationPanel(
    scene: MapScene,
    room: SheetRoom,
    onOpen: (MapRoute) -> Unit,
) {
    val picker = scene.picker
    val selection = lastSeen(picker.selection) ?: return
    val state =
        StationSheetState(
            selection = selection,
            trip = StationTrip.between(scene.location?.fix, selection.detail.summary.coordinate),
            isNearest = selection.detail.id == scene.locator.nearestId,
        )
    val open = { onOpen(MapRoute.Station(selection.detail.id)) }
    PullableSheet(room, SheetActions(open, picker::deselect)) {
        MapStationSheet(state, onOpen, onDeselect = picker::deselect)
    }
}

@Composable
private fun AreaPanel(
    scene: MapScene,
    room: SheetRoom,
) {
    val picker = scene.picker
    val fact = lastSeen(picker.selection?.fact) ?: return
    PullableSheet(room, SheetActions(open = null, close = picker::closeArea)) {
        MapAreaSheet(fact, onClose = picker::closeArea)
    }
}

@Composable
private fun <T : Any> lastSeen(value: T?): T? {
    val kept = remember { mutableStateOf(value) }
    if (value != null) kept.value = value
    return kept.value
}

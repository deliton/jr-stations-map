package net.sakurabit.japanstationmap.feature.map

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.layout.layout
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.paneTitle
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.Constraints
import androidx.compose.ui.unit.dp
import net.sakurabit.japanstationmap.core.data.MapPlaceRecord
import net.sakurabit.japanstationmap.core.data.PlaneSize
import net.sakurabit.japanstationmap.core.data.PlanePoint
import net.sakurabit.japanstationmap.core.design.CalloutPlacement
import net.sakurabit.japanstationmap.core.design.MapCallout
import net.sakurabit.japanstationmap.core.design.MapCalloutContent
import net.sakurabit.japanstationmap.core.design.MapPlace
import net.sakurabit.japanstationmap.core.design.icon
import net.sakurabit.japanstationmap.core.design.resolved

fun MapPlaceRecord.pinned() = MapPlace(name, kind.category.icon, kind.layer, id)

@Composable
fun MapCalloutLayer(
    places: MapPlacesModel,
    top: Double,
    onOpen: (String) -> Unit,
    modifier: Modifier = Modifier,
) {
    val place = places.selected ?: return
    val tip = places.calloutTip ?: return
    BoxWithConstraints(modifier.fillMaxSize()) {
        val size = PlaneSize(maxWidth.value.toDouble(), maxHeight.value.toDouble())
        val spot = CalloutSpot.at(PlanePoint(tip.x, tip.y - top), size)
        if (spot != null) MapPlaceCallout(place, spot, onOpen)
    }
}

@Composable
fun MapPlaceCallout(
    place: MapPlaceRecord,
    spot: CalloutSpot,
    onOpen: (String) -> Unit,
    modifier: Modifier = Modifier,
) {
    val name = place.name.resolved()
    Box(modifier.standing(spot).testTag("map.callout").semantics { paneTitle = name }) {
        MapCallout(
            content = MapCalloutContent(place.pinned(), place.kind.category, place.walkMinutes),
            placement = spot.placement,
            onClick = { onOpen(place.id) },
            tailOffset = spot.tailOffset.dp,
        )
    }
}

private fun Modifier.standing(spot: CalloutSpot): Modifier =
    layout { measurable, _ ->
        val placeable = measurable.measure(Constraints())
        layout(0, 0) {
            val rise = if (spot.placement == CalloutPlacement.AbovePin) placeable.height else 0
            placeable.place(spot.edge.x.dp.roundToPx() - placeable.width / 2, spot.edge.y.dp.roundToPx() - rise)
        }
    }

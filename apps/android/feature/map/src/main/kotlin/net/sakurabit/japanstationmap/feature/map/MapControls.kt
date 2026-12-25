package net.sakurabit.japanstationmap.feature.map

import androidx.compose.animation.animateColorAsState
import androidx.compose.foundation.background
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.pluralStringResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import net.sakurabit.japanstationmap.core.data.LocalizedText
import net.sakurabit.japanstationmap.core.design.ContinuousShape
import net.sakurabit.japanstationmap.core.design.JRColor
import net.sakurabit.japanstationmap.core.design.JRText
import net.sakurabit.japanstationmap.core.design.JRTextStyle
import net.sakurabit.japanstationmap.core.design.LayerChip
import net.sakurabit.japanstationmap.core.design.MapLayer
import net.sakurabit.japanstationmap.core.design.Motion
import net.sakurabit.japanstationmap.core.design.PlainButton
import net.sakurabit.japanstationmap.core.design.Radius
import net.sakurabit.japanstationmap.core.design.Size
import net.sakurabit.japanstationmap.core.design.Space
import net.sakurabit.japanstationmap.core.design.innerBorder
import net.sakurabit.japanstationmap.core.design.reduceMotion
import net.sakurabit.japanstationmap.core.design.resolved
import java.util.Locale

data class AreaChipState(
    val town: LocalizedText,
    val isOn: Boolean,
)

@Composable
fun MapControls(
    layers: Set<MapLayer>,
    onLayer: (MapLayer, Boolean) -> Unit,
    area: AreaChipState?,
    onArea: () -> Unit,
    modifier: Modifier = Modifier,
) {
    Column(modifier.fillMaxWidth().padding(top = Space.pt8), horizontalAlignment = Alignment.End) {
        Row(
            modifier =
                Modifier
                    .fillMaxWidth()
                    .horizontalScroll(rememberScrollState())
                    .padding(horizontal = Space.pt16),
            horizontalArrangement = Arrangement.spacedBy(Space.pt8),
        ) {
            for (layer in MapLayer.entries) {
                LayerChip(
                    layer = layer,
                    isOn = layer in layers,
                    onChange = { onLayer(layer, it) },
                    modifier = Modifier.testTag("map.layer.${layer.id}"),
                )
            }
        }
        Box(Modifier.heightIn(min = Size.hit).padding(horizontal = Space.pt16)) {
            if (area != null) AreaChip(area, onArea)
        }
    }
}

@Composable
fun AreaChip(
    state: AreaChipState,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
) {
    val shape = ContinuousShape(Radius.pt8)
    val town = state.town.resolved()
    val label = stringResource(R.string.map_town_fact, town)
    val change = Motion.respecting(reduceMotion(), Motion.snappy<Color>())
    val fill by animateColorAsState((if (state.isOn) JRColor.Floating else JRColor.InkSurface).color, change)
    val edge by animateColorAsState((if (state.isOn) JRColor.Floating else JRColor.ChromeBorder).color, change)
    PlainButton(
        onClick = onClick,
        modifier =
            modifier
                .testTag("map.area.chip")
                .semantics {
                    contentDescription = label
                    selected = state.isOn
                },
    ) {
        Box(Modifier.heightIn(min = Size.hit), contentAlignment = Alignment.Center) {
            JRText(
                text = town.uppercase(Locale.ROOT),
                style = JRTextStyle.Badge,
                color = (if (state.isOn) JRColor.OnFloating else JRColor.OnDarkSecondary).color,
                modifier =
                    Modifier
                        .background(fill, shape)
                        .innerBorder(1.dp, edge, shape)
                        .padding(vertical = Space.pt5, horizontal = Space.pt10),
            )
        }
    }
}

@Composable
fun MapStatusLabel(
    status: MapStatus,
    modifier: Modifier = Modifier,
) {
    JRText(
        text = status.text(),
        style = JRTextStyle.Status,
        color = JRColor.OnFloating.color,
        modifier =
            modifier
                .testTag("map.status")
                .semantics { liveRegion = LiveRegionMode.Polite }
                .background(JRColor.Floating.color, CircleShape)
                .padding(vertical = Space.pt8, horizontal = Space.pt14),
    )
}

@Composable
private fun MapStatus.text(): String =
    when (this) {
        MapStatus.Missing -> stringResource(R.string.map_status_missing)
        MapStatus.Loading -> stringResource(R.string.map_status_loading)
        MapStatus.Unreadable -> stringResource(R.string.map_status_unreadable)
        MapStatus.Empty -> stringResource(R.string.map_status_empty)
        is MapStatus.Stations -> pluralStringResource(R.plurals.map_status_stations, total, total)
        is MapStatus.Part -> stringResource(R.string.map_status_part, total, shown)
    }

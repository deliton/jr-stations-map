package net.sakurabit.japanstationmap.core.design

import androidx.annotation.StringRes
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.toggleableState
import androidx.compose.ui.state.ToggleableState
import androidx.compose.ui.unit.dp
import net.sakurabit.japanstationmap.core.data.PinLayer

enum class MapLayer(
    val id: String,
    @param:StringRes val title: Int,
    val icon: JRIcons?,
    val pin: PinLayer?,
) {
    Stations("stations", R.string.design_layer_stations, icon = null, pin = null),
    History("history", R.string.design_layer_history, JRIcons.ClockHistory, PinLayer.History),
    Sights("sights", R.string.design_layer_sights, JRIcons.Star, PinLayer.Sights),
}

@Composable
fun LayerChip(
    layer: MapLayer,
    isOn: Boolean,
    onChange: (Boolean) -> Unit,
    modifier: Modifier = Modifier,
) {
    val shape = ContinuousShape(Radius.pt12)
    val fill = if (isOn) JRColor.Floating else JRColor.ChromeOverlay
    val border = if (isOn) JRColor.Floating else JRColor.ChromeBorder
    val text = if (isOn) JRColor.OnFloating else JRColor.OnDarkSecondary
    PlainButton(
        onClick = { onChange(!isOn) },
        modifier = modifier.semantics { toggleableState = ToggleableState(isOn) },
        role = Role.Switch,
    ) {
        Row(
            modifier =
                Modifier
                    .background(fill.color, shape)
                    .innerBorder(1.dp, border.color, shape)
                    .heightIn(min = Size.hit)
                    .padding(horizontal = Space.pt14),
            horizontalArrangement = Arrangement.spacedBy(Space.pt8),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            LayerChipMarker(layer)
            JRText(stringResource(layer.title), JRTextStyle.Chip, text.color)
        }
    }
}

@Composable
private fun LayerChipMarker(layer: MapLayer) {
    if (layer.icon == null || layer.pin == null) {
        Box(
            Modifier
                .size(10.dp)
                .background(JRColor.OnColored.color, CircleShape)
                .innerBorder(2.dp, JRColor.LineKyoto.color, CircleShape),
        )
    } else {
        IconTile(
            look = IconTileLook(layer.icon, Size.icon2XS, layer.pin.onTint.color, layer.pin.tint.color),
            size = Size.icon,
            shape = CircleShape,
        )
    }
}

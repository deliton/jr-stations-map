package net.sakurabit.japanstationmap.core.design

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import net.sakurabit.japanstationmap.core.data.PlaceCategory

enum class CalloutPlacement {
    AbovePin,
    BelowPin,
}

data class MapCalloutContent(
    val place: MapPlace,
    val category: PlaceCategory,
    val walkMinutes: Int? = null,
)

object MapCalloutFrame {
    const val WIDTH = 236.0
}

@Composable
fun MapCallout(
    content: MapCalloutContent,
    placement: CalloutPlacement,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    tailOffset: Dp = 0.dp,
) {
    val tint = content.place.layer.tint.color
    PlainButton(onClick, modifier.width(MapCalloutFrame.WIDTH.dp)) {
        Column(horizontalAlignment = Alignment.CenterHorizontally) {
            val tail = Modifier.offset(x = tailOffset).size(14.dp, 8.dp)
            if (placement == CalloutPlacement.BelowPin) Box(tail.background(tint, PinTail(pointsUp = true)))
            CalloutBox(content)
            if (placement == CalloutPlacement.AbovePin) Box(tail.background(tint, PinTail()))
        }
    }
}

@Composable
private fun CalloutBox(content: MapCalloutContent) {
    val shape = ContinuousShape(Radius.pt14)
    val layer = content.place.layer
    Row(
        modifier =
            Modifier
                .fillMaxWidth()
                .jrShadow(JRShadow.callout, shape)
                .background(JRColor.InkSurface.color, shape)
                .innerBorder(1.5.dp, layer.tint.color, shape)
                .padding(start = Space.pt12, top = Space.pt10, end = Space.pt10, bottom = Space.pt10),
        horizontalArrangement = Arrangement.spacedBy(Space.pt10),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        CalloutTexts(content, Modifier.weight(1f))
        IconTile(
            look = IconTileLook(JRIcons.ArrowRight, Size.iconSM, layer.onTint.color, layer.tint.color),
            size = 32.dp,
            shape = ContinuousShape(Radius.pt10),
            modifier = Modifier.jrShadow(JRShadow.callout, ContinuousShape(Radius.pt10)),
        )
    }
}

@Composable
private fun CalloutTexts(
    content: MapCalloutContent,
    modifier: Modifier,
) {
    Column(modifier, verticalArrangement = Arrangement.spacedBy(Space.pt3)) {
        NamePair(content.place.name, NamePairLook.callout)
        Row(
            horizontalArrangement = Arrangement.spacedBy(Space.pt6),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Box(Modifier.size(8.dp).background(content.place.layer.tint.color, CircleShape))
            JRText(calloutMeta(content), JRTextStyle.Meta, JRColor.OnDarkSecondary.color)
        }
    }
}

@Composable
private fun calloutMeta(content: MapCalloutContent): String {
    val category = stringResource(content.category.title)
    val minutes = content.walkMinutes ?: return category
    return stringResource(R.string.design_callout_meta, category, minutes)
}

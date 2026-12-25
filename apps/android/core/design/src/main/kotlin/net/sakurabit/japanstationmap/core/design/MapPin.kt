package net.sakurabit.japanstationmap.core.design

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Outline
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.Shape
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import net.sakurabit.japanstationmap.core.data.LocalizedText
import net.sakurabit.japanstationmap.core.data.PinLayer
import net.sakurabit.japanstationmap.core.design.Size as JRSize

data class PinTail(
    val pointsUp: Boolean = false,
) : Shape {
    override fun createOutline(
        size: Size,
        layoutDirection: LayoutDirection,
        density: Density,
    ): Outline {
        val base = if (pointsUp) size.height else 0f
        return Outline.Generic(tail(Rect(0f, base, size.width, size.height - base)))
    }

    companion object {
        fun tail(box: Rect): Path =
            Path().apply {
                moveTo(box.left, box.top)
                lineTo(box.right, box.top)
                lineTo(box.left + box.width / 2, box.bottom)
                close()
            }
    }
}

data class MapPinSize(
    val diameter: Dp,
    val icon: Dp,
) {
    companion object {
        val tailWidth = 12.dp
        val tailHeight = 8.dp
        val overlap = 1.dp
        val large = MapPinSize(diameter = JRSize.pinLarge, icon = JRSize.icon)
        val small = MapPinSize(diameter = JRSize.pin, icon = JRSize.iconSM)
    }
}

data class MapPlace(
    val name: LocalizedText,
    val icon: JRIcons,
    val layer: PinLayer,
    val id: String = name.japanese,
)

@Composable
fun MapPin(
    place: MapPlace,
    size: MapPinSize,
    modifier: Modifier = Modifier,
) {
    val label = place.name.resolved()
    val white = JRColor.OnColored.color
    Box(
        modifier =
            modifier
                .clearAndSetSemantics { contentDescription = label }
                .size(size.diameter, size.diameter + MapPinSize.tailHeight - MapPinSize.overlap),
        contentAlignment = Alignment.TopCenter,
    ) {
        Box(
            modifier =
                Modifier
                    .size(size.diameter)
                    .jrShadow(JRShadow.pin, CircleShape)
                    .background(place.layer.tint.color, CircleShape),
            contentAlignment = Alignment.Center,
        ) {
            JRIcon(
                icon = place.icon,
                size = size.icon,
                color = place.layer.onTint.color,
                modifier = Modifier.castShadow(JRShadow.pin, place.icon),
            )
            Box(Modifier.size(size.diameter).ringShadow(JRShadow.pin, 2.5.dp).innerBorder(2.5.dp, white, CircleShape))
        }
        Box(
            Modifier
                .offset(y = size.diameter - MapPinSize.overlap)
                .size(MapPinSize.tailWidth, MapPinSize.tailHeight)
                .jrShadow(JRShadow.pin, PinTail())
                .background(white, PinTail()),
        )
    }
}

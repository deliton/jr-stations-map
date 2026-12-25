package net.sakurabit.japanstationmap.core.design

import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.graphics.Shape
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.unit.Dp

@Composable
fun JRIcon(
    icon: JRIcons,
    size: Dp,
    color: Color,
    modifier: Modifier = Modifier,
) {
    Image(
        painter = painterResource(icon.resource),
        contentDescription = null,
        modifier = modifier.size(size),
        colorFilter = ColorFilter.tint(color),
    )
}

data class IconTileLook(
    val icon: JRIcons,
    val iconSize: Dp,
    val foreground: Color,
    val background: Color,
)

@Composable
fun IconTile(
    look: IconTileLook,
    size: Dp,
    shape: Shape,
    modifier: Modifier = Modifier,
) {
    Box(modifier.size(size).background(look.background, shape), contentAlignment = Alignment.Center) {
        JRIcon(look.icon, look.iconSize, look.foreground)
    }
}

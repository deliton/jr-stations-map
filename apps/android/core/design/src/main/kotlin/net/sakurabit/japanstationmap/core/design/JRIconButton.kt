package net.sakurabit.japanstationmap.core.design

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.Dp

data class JRIconButtonKind(
    val size: Dp,
    val radius: Dp,
    val iconSize: Dp,
    val background: JRColor?,
    val foreground: JRColor,
) {
    companion object {
        val floating =
            JRIconButtonKind(Size.hit, Radius.pt14, Size.iconLG, JRColor.Floating, JRColor.OnFloating)
        val fab = JRIconButtonKind(Size.fab, Radius.pt14, Size.iconLG, JRColor.Floating, JRColor.Accent)
        val square = JRIconButtonKind(Size.buttonLarge, Radius.pt14, Size.icon, JRColor.Surface, JRColor.Ink)
        val plain = JRIconButtonKind(Size.hit, Radius.pt12, Size.iconLG, background = null, JRColor.Ink)
        val dark = JRIconButtonKind(Size.hit, Radius.pt14, Size.iconLG, JRColor.ChromeButton, JRColor.OnDark)
    }
}

@Composable
fun JRIconButton(
    icon: JRIcons,
    label: String,
    kind: JRIconButtonKind,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
) {
    PlainButton(onClick, modifier.semantics { contentDescription = label }) {
        Box(
            Modifier
                .size(kind.size)
                .background(kind.background?.color ?: Color.Transparent, ContinuousShape(kind.radius)),
            contentAlignment = Alignment.Center,
        ) {
            JRIcon(icon, kind.iconSize, kind.foreground.color)
        }
    }
}

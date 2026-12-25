package net.sakurabit.japanstationmap.core.design

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.semantics.Role

@Composable
fun PlainButton(
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    role: Role? = Role.Button,
    content: @Composable BoxScope.() -> Unit,
) {
    val interaction = remember { MutableInteractionSource() }
    val isPressed by interaction.collectIsPressedAsState()
    Box(
        modifier =
            modifier
                .clickable(interaction, indication = null, role = role, onClick = onClick)
                .graphicsLayer { alpha = if (isPressed) Motion.PRESSED_OPACITY else 1f },
        contentAlignment = Alignment.CenterStart,
        propagateMinConstraints = true,
        content = content,
    )
}

@Composable
fun SearchRowButton(
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    content: @Composable BoxScope.() -> Unit,
) {
    val interaction = remember { MutableInteractionSource() }
    val isPressed by interaction.collectIsPressedAsState()
    val page = JRColor.BgPage.color
    Box(
        modifier =
            modifier
                .background(if (isPressed) page else Color.Transparent)
                .clickable(interaction, indication = null, role = Role.Button, onClick = onClick),
        content = content,
    )
}

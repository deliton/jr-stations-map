package net.sakurabit.japanstationmap.core.design

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.runtime.compositionLocalOf
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.graphics.BlendMode
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.CompositingStrategy
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp

data class JRButtonFrame(val height: Dp, val radius: Dp, val padding: Dp, val gap: Dp, val iconSize: Dp)

data class JRButtonPaint(
    val background: JRColor?,
    val foreground: JRColor,
    val iconTint: JRColor = foreground,
    val border: JRColor? = null
)

data class JRButtonKind(
    val frame: JRButtonFrame,
    val text: JRTextStyle,
    val paint: JRButtonPaint,
    val fillsWidth: Boolean = true
) {
    companion object {
        private val sheetFrame = JRButtonFrame(Size.button, Radius.pt14, Space.pt20, Space.pt8, Size.iconMD)
        private val ctaFrame = JRButtonFrame(Size.buttonXL, Radius.pt16, Space.pt20, Space.pt10, Size.icon)
        private val smallFrame = JRButtonFrame(Size.buttonSmall, Radius.pt12, Space.pt14, Space.pt8, Size.iconSM)
        private val chipFrame = JRButtonFrame(Size.hit, Radius.pt14, Space.pt14, Space.pt6, Size.iconMD)
        private val primaryPaint = JRButtonPaint(JRColor.PrimaryFill, JRColor.OnPrimary)
        private val floatingPaint = JRButtonPaint(JRColor.Floating, JRColor.OnFloating)

        val primary = JRButtonKind(sheetFrame, JRTextStyle.Button, primaryPaint)
        val secondary =
            JRButtonKind(sheetFrame, JRTextStyle.Button, JRButtonPaint(JRColor.SurfaceSecondary, JRColor.Ink))
        val primaryLarge =
            JRButtonKind(sheetFrame.copy(height = Size.buttonLarge), JRTextStyle.Button, primaryPaint)
        val ctaLight =
            JRButtonKind(ctaFrame, JRTextStyle.Cta, floatingPaint.copy(iconTint = JRColor.Accent))
        val ctaOutline =
            JRButtonKind(
                ctaFrame,
                JRTextStyle.Cta,
                JRButtonPaint(background = null, foreground = JRColor.OnColored, border = JRColor.ChromeBorder)
            )
        val small = JRButtonKind(smallFrame, JRTextStyle.Chip, floatingPaint, fillsWidth = false)
        val chip = JRButtonKind(chipFrame, JRTextStyle.Chip, floatingPaint, fillsWidth = false)
        val chipOnDark =
            JRButtonKind(
                chipFrame,
                JRTextStyle.Chip,
                JRButtonPaint(JRColor.ChromeButton, JRColor.OnDark),
                fillsWidth = false
            )
    }
}

val LocalIsEnabled = compositionLocalOf { true }

@Composable
fun JRButton(
    title: String,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    kind: JRButtonKind = JRButtonKind.primary,
    icon: JRIcons? = null
) {
    val interaction = remember { MutableInteractionSource() }
    val isPressed by interaction.collectIsPressedAsState()
    val isEnabled = LocalIsEnabled.current
    JRButtonChrome(
        kind = kind,
        isPressed = isPressed,
        modifier =
            modifier
                .alpha(if (isEnabled) 1f else DISABLED_OPACITY)
                .clip(ContinuousShape(kind.frame.radius))
                .clickable(interaction, null, isEnabled, role = Role.Button, onClick = onClick)
    ) {
        JRButtonLabel(title, icon, kind)
    }
}

@Composable
fun JRButtonLabel(title: String, icon: JRIcons?, kind: JRButtonKind, modifier: Modifier = Modifier) {
    Row(
        modifier = modifier,
        horizontalArrangement = Arrangement.spacedBy(kind.frame.gap),
        verticalAlignment = Alignment.CenterVertically
    ) {
        if (icon != null) JRIcon(icon, kind.frame.iconSize, kind.paint.iconTint.color)
        JRText(
            text = title,
            style = kind.text,
            color = kind.paint.foreground.color,
            modifier = Modifier.weight(1f, fill = false),
            fit = TextFit(maxLines = 2, align = TextAlign.Center)
        )
    }
}

@Composable
fun JRButtonChrome(
    kind: JRButtonKind,
    isPressed: Boolean,
    modifier: Modifier = Modifier,
    label: @Composable () -> Unit
) {
    val shape = ContinuousShape(kind.frame.radius)
    val fill = kind.paint.background?.color ?: Color.Transparent
    val border = kind.paint.border?.color
    Row(
        modifier =
            modifier
                .then(if (kind.fillsWidth) Modifier.fillMaxWidth() else Modifier)
                .darkened(isPressed)
                .background(fill, shape)
                .then(if (border != null) Modifier.innerBorder(1.dp, border, shape) else Modifier)
                .heightIn(min = kind.frame.height)
                .padding(horizontal = kind.frame.padding),
        horizontalArrangement = Arrangement.Center,
        verticalAlignment = Alignment.CenterVertically
    ) { label() }
}

private const val DISABLED_OPACITY = 0.4f
private const val PRESSED_WHITE = 0.88f

private fun Modifier.darkened(isPressed: Boolean): Modifier {
    if (!isPressed) return this
    return graphicsLayer { compositingStrategy = CompositingStrategy.Offscreen }.drawWithContent {
        drawContent()
        drawRect(Color.Black.copy(alpha = 1 - PRESSED_WHITE), blendMode = BlendMode.SrcAtop)
    }
}

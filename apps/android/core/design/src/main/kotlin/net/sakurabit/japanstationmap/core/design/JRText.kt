package net.sakurabit.japanstationmap.core.design

import androidx.compose.foundation.text.BasicText
import androidx.compose.foundation.text.TextAutoSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.ReadOnlyComposable
import androidx.compose.runtime.compositionLocalOf
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalResources
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.text
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.PlatformTextStyle
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.intl.LocaleList
import androidx.compose.ui.text.style.LineHeightStyle
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextMotion
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.TextUnit
import androidx.compose.ui.unit.dp

val LocalFontScale = compositionLocalOf<Float?> { null }

@Composable
@ReadOnlyComposable
fun fontScale(): Float = LocalFontScale.current ?: LocalDensity.current.fontScale

@Composable
@ReadOnlyComposable
fun isAccessibilitySize(): Boolean = fontScale() >= JRTextScale.ACCESSIBILITY_FONT_SCALE

data class TextFit(
    val maxLines: Int = Int.MAX_VALUE,
    val align: TextAlign = TextAlign.Start,
    val minScale: Float = 1f,
    val wraps: Boolean = true,
) {
    companion object {
        val oneLine = TextFit(maxLines = 1)
        val centered = TextFit(align = TextAlign.Center)
        val fixed = TextFit(maxLines = 1, wraps = false)
    }
}

@Composable
fun JRText(
    text: String,
    style: JRTextStyle,
    color: Color,
    modifier: Modifier = Modifier,
    fit: TextFit = TextFit(),
) {
    JRText(AnnotatedString(text), style, color, modifier, fit)
}

@Composable
fun JRText(
    text: AnnotatedString,
    style: JRTextStyle,
    color: Color,
    modifier: Modifier = Modifier,
    fit: TextFit = TextFit(),
) {
    val textStyle = style.textStyle(color, fit.align)
    val breaks = fit.maxLines > 1 && LineBreaks.apply(text)
    val shown = if (breaks) remember(text) { LineBreaks.afterHyphens(text) } else text
    val drawn = remember { DrawnSize() }
    BasicText(
        text = shown,
        modifier =
            modifier
                .then(if (breaks) Modifier.semantics { this.text = text } else Modifier)
                .framed(style.lineFrame(), drawn),
        style = textStyle,
        overflow = if (fit.wraps) TextOverflow.Ellipsis else TextOverflow.Visible,
        softWrap = fit.wraps,
        maxLines = fit.maxLines,
        autoSize = autoSize(textStyle.fontSize, fit.minScale),
        onTextLayout = { drawn.scale = it.layoutInput.style.fontSize.value / textStyle.fontSize.value },
    )
}

private fun autoSize(
    size: TextUnit,
    minScale: Float,
): TextAutoSize? {
    if (minScale >= 1f) return null
    return TextAutoSize.StepBased(minFontSize = size * minScale, maxFontSize = size, stepSize = size * 0.01f)
}

@Composable
fun JRTextStyle.textStyle(
    color: Color,
    align: TextAlign = TextAlign.Start,
): TextStyle {
    val size = scale.size(metrics.size, fontScale())
    val density = LocalDensity.current
    return TextStyle(
        color = color,
        fontSize = density.points(size),
        fontFamily = JRFonts.family(face, LocalResources.current),
        letterSpacing = density.points(metrics.tracking * size / metrics.size),
        lineHeight = with(density) { lineFrame().pitch.toSp() },
        lineHeightStyle = spacingBelow,
        localeList = LocaleList(if (isJapanese()) "ja,en" else "en,ja"),
        platformStyle = PlatformTextStyle(includeFontPadding = false),
        textAlign = align,
        textMotion = TextMotion.Animated,
    )
}

@Composable
fun JRTextStyle.lineFrame(): LineFrame {
    val size = scale.size(metrics.size, fontScale()) * LocalDensity.current.density
    return LineFrame(
        ascent = size * face.ascent,
        height = size * face.lineHeight,
        spacing = size * metrics.lineSpacing / metrics.size,
    )
}

private val spacingBelow =
    LineHeightStyle(
        alignment = LineHeightStyle.Alignment.Top,
        trim = LineHeightStyle.Trim.None,
    )

private fun Density.points(value: Float): TextUnit = value.dp.toSp()

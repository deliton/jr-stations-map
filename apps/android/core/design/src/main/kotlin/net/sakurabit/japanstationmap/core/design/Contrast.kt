package net.sakurabit.japanstationmap.core.design

import androidx.compose.ui.graphics.Color
import net.sakurabit.japanstationmap.core.data.LineSummary
import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow

data class SRGB(
    val red: Double,
    val green: Double,
    val blue: Double,
) {
    constructor(hex: Int) : this(
        red = ((hex shr 16) and 0xFF) / 255.0,
        green = ((hex shr 8) and 0xFF) / 255.0,
        blue = (hex and 0xFF) / 255.0,
    )

    val color: Color get() = Color(red.toFloat(), green.toFloat(), blue.toFloat())

    val luminance: Double get() = 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)

    fun contrast(other: SRGB): Double {
        val lighter = max(luminance, other.luminance)
        val darker = min(luminance, other.luminance)
        return (lighter + 0.05) / (darker + 0.05)
    }

    fun mixed(
        other: SRGB,
        amount: Double,
    ): SRGB =
        SRGB(
            red = red + (other.red - red) * amount,
            green = green + (other.green - green) * amount,
            blue = blue + (other.blue - blue) * amount,
        )

    companion object {
        private const val HEX_DIGITS = 6
        private const val HEX_RADIX = 16

        val white = SRGB(1.0, 1.0, 1.0)
        val ink = SRGB(0x0B1220)

        fun parse(text: String?): SRGB? =
            text?.takeIf { it.length == HEX_DIGITS }?.toIntOrNull(HEX_RADIX)?.let { SRGB(it) }

        private fun linear(channel: Double): Double =
            if (channel <= 0.03928) channel / 12.92 else ((channel + 0.055) / 1.055).pow(2.4)
    }
}

object Contrast {
    const val TEXT = 4.5
}

data class LineSwatch(
    val fill: SRGB,
    val label: SRGB,
) {
    companion object {
        const val MIX_STEPS = 20
        const val CLOSE_MIX = 6

        fun of(color: SRGB): LineSwatch =
            darkened(color)?.let { LineSwatch(fill = it, label = SRGB.white) }
                ?: LineSwatch(fill = color, label = SRGB.ink)

        fun darkened(color: SRGB): SRGB? =
            (0..CLOSE_MIX)
                .map { color.mixed(SRGB.ink, it.toDouble() / MIX_STEPS) }
                .firstOrNull { SRGB.white.contrast(it) >= Contrast.TEXT }
    }
}

object LineColor {
    val fallbackRGB = SRGB(0.45, 0.47, 0.5)
    val fallback: Color = fallbackRGB.color

    fun rgb(hex: String?): SRGB = SRGB.parse(hex) ?: fallbackRGB

    fun color(hex: String?): Color = rgb(hex).color

    fun swatch(hex: String?): LineSwatch = LineSwatch.of(rgb(hex))

    fun color(line: LineSummary): Color = color(line.colorHex)
}

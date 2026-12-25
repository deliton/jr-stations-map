package net.sakurabit.japanstationmap.feature.station

import net.sakurabit.japanstationmap.core.design.LineColor
import net.sakurabit.japanstationmap.core.design.SRGB

object LineMapColor {
    val background = SRGB(0x0E1626)
    const val CONTRAST = 3.0
    private const val STEPS = 40
    private const val BEAD_CONTRAST = 1.7

    fun line(hex: String?): SRGB = SRGB.parse(hex)?.let(::readable) ?: LineColor.fallbackRGB

    fun bead(hex: String?): SRGB {
        val color = SRGB.parse(hex) ?: return SRGB.white
        return if (readable(color).contrast(SRGB.white) < BEAD_CONTRAST) background else SRGB.white
    }

    fun readable(color: SRGB): SRGB {
        val mixes = (0..STEPS).map { color.mixed(SRGB.white, it.toDouble() / STEPS) }
        return mixes.firstOrNull { it.contrast(background) >= CONTRAST } ?: mixes.last()
    }
}

package net.sakurabit.japanstationmap.feature.map

import kotlin.math.IEEErem
import kotlin.math.abs
import kotlin.math.floor
import kotlin.math.max
import kotlin.math.min

data class Tint(
    val red: Double,
    val green: Double,
    val blue: Double,
    val alpha: Double = 1.0,
) {
    val channels: List<Double> get() = listOf(red, green, blue)

    fun mixed(
        other: Tint,
        share: Double,
    ) = Tint(
        red + (other.red - red) * share,
        green + (other.green - green) * share,
        blue + (other.blue - blue) * share,
        alpha + (other.alpha - alpha) * share,
    )

    fun over(ground: Tint) =
        Tint(
            red * alpha + ground.red * (1 - alpha),
            green * alpha + ground.green * (1 - alpha),
            blue * alpha + ground.blue * (1 - alpha),
        )

    val css: String
        get() = "#" + channels.joinToString("") { "%02x".format(floor(it * FULL + 0.5).toInt()) }

    companion object {
        const val FULL = 255.0

        fun of(
            red: Int,
            green: Int,
            blue: Int,
            alpha: Int = 255,
        ) = Tint(red / FULL, green / FULL, blue / FULL, alpha / FULL)
    }
}

data class Tone(
    val hue: Double,
    val saturation: Double,
    val value: Double,
) {
    fun tint(): Tint {
        val parts =
            listOf(5.0, 3.0, 1.0).map { start ->
                val place = start + hue / 60
                val turn = place - floor(place / 6) * 6
                value * (1 - saturation * max(0.0, minOf(turn, 4 - turn, 1.0)))
            }
        return Tint(parts[0], parts[1], parts[2])
    }

    companion object {
        fun of(color: Tint): Tone {
            val value = color.channels.max()
            val spread = value - color.channels.min()
            if (spread <= 0) return Tone(0.0, 0.0, value)
            val sixth =
                when (value) {
                    color.red -> (color.green - color.blue) / spread
                    color.green -> 2 + (color.blue - color.red) / spread
                    else -> 4 + (color.red - color.green) / spread
                }
            return Tone(sixth * 60, spread / value, value)
        }
    }
}

data class LineTint(
    val light: Tint,
    val dark: Tint,
) {
    fun color(share: Double): Tint = light.mixed(dark, share)

    companion object {
        val brightHues = listOf(60.0, 180.0, 300.0)
        val darkHue = listOf(240.0)

        fun of(base: Tint): LineTint {
            val tone = Tone.of(base)
            val light =
                Tone(turn(tone.hue, brightHues, 6.0), tone.saturation * 0.88, min(1.0, tone.value + 0.09))
            val dark = Tone(turn(tone.hue, darkHue, 11.0), min(1.0, tone.saturation * 1.07), tone.value * 0.89)
            return LineTint(light.tint(), dark.tint())
        }

        fun turn(
            hue: Double,
            targets: List<Double>,
            limit: Double,
        ): Double = hue + clamped(targets.map { (it - hue).IEEErem(360.0) }.minBy { abs(it) }, -limit, limit)
    }
}

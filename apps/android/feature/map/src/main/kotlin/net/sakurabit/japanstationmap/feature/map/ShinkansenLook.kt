package net.sakurabit.japanstationmap.feature.map

import net.sakurabit.japanstationmap.core.design.SoftStroke

object ShinkansenLook {
    const val UNIT = 0.4133
    const val CORE = 4.0
    const val CASING = 9.0
    val glow: List<SoftStroke> = SoftStroke.blurred(width = 16.0, blur = 5.0, opacity = 0.55, steps = 3)
}

object ShinkansenWind {
    const val OFFSET = 7.5
    const val WIDTH = 1.1
    const val OPACITY = 0.7
    const val SECONDS = 1.4
    val pattern: List<Double> = listOf(70.0, 210.0, 30.0, 210.0).map { it * ShinkansenLook.UNIT }
    val period: Double = pattern.sum()
}

object ShinkansenSilver {
    const val TURN = 0.55
    val dull = Tint.of(127, 166, 232, 128)
    val silver = Tint.of(220, 235, 255)
    val white = Tint.of(255, 255, 255)
    val casing = Tint.of(11, 18, 32)

    fun tone(share: Double): Tint {
        val held = clamped(share, 0.0, 1.0)
        return if (held < TURN) {
            dull.mixed(silver, held / TURN)
        } else {
            silver.mixed(white, (held - TURN) / (1 - TURN))
        }
    }

    fun onCasing(share: Double): Tint = tone(share).over(casing)
}

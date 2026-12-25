package net.sakurabit.japanstationmap.core.design

import kotlin.math.abs
import kotlin.math.exp
import kotlin.math.sqrt

data class SoftStroke(
    val width: Double,
    val opacity: Double,
) {
    companion object {
        fun normal(value: Double): Double = 0.5 * erfc(-value / sqrt(2.0))

        fun blurred(
            width: Double,
            blur: Double,
            opacity: Double,
            steps: Int,
        ): List<SoftStroke> {
            val reach = width / 2 + 2 * blur
            var covered = 0.0
            return List(steps) { step ->
                val middle = reach * (1 - (step + 0.5) / steps)
                val strength = normal((middle + width / 2) / blur) - normal((middle - width / 2) / blur)
                val added = 1 - (1 - opacity * strength) / (1 - covered)
                covered = opacity * strength
                SoftStroke(width = 2 * reach * (1 - step.toDouble() / steps), opacity = added)
            }
        }

        private val erfcTerms =
            doubleArrayOf(
                -1.26551223,
                1.00002368,
                0.37409196,
                0.09678418,
                -0.18628806,
                0.27886807,
                -1.13520398,
                1.48851587,
                -0.82215223,
                0.17087277,
            )

        fun erfc(value: Double): Double {
            val size = abs(value)
            val share = 1 / (1 + 0.5 * size)
            val series = erfcTerms.foldRight(0.0) { term, sum -> term + share * sum }
            val tail = share * exp(-size * size + series)
            return if (value >= 0) tail else 2 - tail
        }
    }
}

package net.sakurabit.japanstationmap.core.design

import androidx.compose.foundation.text.TextAutoSize
import androidx.compose.foundation.text.modifiers.TextAutoSizeLayoutScope
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.TextLayoutResult
import androidx.compose.ui.unit.Constraints
import androidx.compose.ui.unit.TextUnit
import kotlin.math.roundToInt

internal data class WholeWordSize(private val size: TextUnit, private val minScale: Float) : TextAutoSize {
    override fun TextAutoSizeLayoutScope.getFontSize(constraints: Constraints, text: AnnotatedString): TextUnit {
        val steps = ((1 - minScale) * STEPS_PER_SIZE).roundToInt()
        val sizes = (0..steps).map { size * (1 - it.toFloat() / STEPS_PER_SIZE) }
        return sizes.firstOrNull { performLayout(constraints, text, it).keepsWords() } ?: sizes.last()
    }

    private fun TextLayoutResult.keepsWords(): Boolean {
        if (hasVisualOverflow || isLineEllipsized(lineCount - 1)) return false
        val text = layoutInput.text
        return (0 until lineCount - 1).none { line -> splitsWord(text, getLineEnd(line)) }
    }

    companion object {
        private const val STEPS_PER_SIZE = 100
        private const val FIRST_KANA = '\u3040'

        fun splitsWord(text: CharSequence, index: Int): Boolean =
            index in 1 until text.length && isSpelled(text[index - 1]) && isSpelled(text[index])

        private fun isSpelled(letter: Char): Boolean = letter.isLetterOrDigit() && letter < FIRST_KANA
    }
}

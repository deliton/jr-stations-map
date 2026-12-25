package net.sakurabit.japanstationmap.core.design

import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.LinkAnnotation
import androidx.compose.ui.text.TextLayoutResult
import androidx.compose.ui.text.TextMeasurer
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.unit.Constraints
import java.text.BreakIterator
import java.util.Locale

object LastLine {
    private const val FEWEST_WORDS = 2
    private const val FEWEST_CHARACTERS = 4
    private const val FIRST_KANA = '\u3040'

    fun start(text: String, from: Int): Int {
        val places = BreakIterator.getLineInstance(Locale.ROOT).apply { setText(text) }
        var start = from
        while (start > 0 && isLonely(text, start, places)) start = places.preceding(start)
        return if (start > 0) start else from
    }

    private fun isLonely(text: String, start: Int, places: BreakIterator): Boolean {
        val line = text.substring(start).trimEnd()
        if (line.any { it >= FIRST_KANA }) return line.length < FEWEST_CHARACTERS
        val words = generateSequence(places.following(start)) { if (it < text.length) places.following(it) else null }
        return words.count() < FEWEST_WORDS
    }

    fun rebalanced(layout: TextLayoutResult): TextLayoutResult? {
        val text = layout.layoutInput.text
        val isLimited = layout.layoutInput.maxLines != Int.MAX_VALUE
        if (isLimited || layout.lineCount != 2 || layout.hasVisualOverflow || !canMove(text)) return null
        val end = layout.getLineStart(1)
        val start = start(text.text, end)
        if (start == end) return null
        return broken(layout, start)?.takeIf { it.lineCount == 2 && !it.hasVisualOverflow }
    }

    private fun canMove(text: AnnotatedString): Boolean = '\n' !in text.text && !text.hasLinkAnnotations(0, text.length)

    private fun broken(layout: TextLayoutResult, start: Int): TextLayoutResult? {
        val input = layout.layoutInput
        val locales = input.style.localeList ?: return null
        val text = buildAnnotatedString {
            append(input.text.subSequence(0, if (input.text[start - 1] == ' ') start - 1 else start))
            append("\n")
            append(input.text.subSequence(start, input.text.length))
        }
        val measurer =
            TextMeasurer(input.fontFamilyResolver, locales, input.density, input.layoutDirection, cacheSize = 0)
        return measurer.measure(
            text = text,
            style = input.style,
            overflow = input.overflow,
            softWrap = input.softWrap,
            maxLines = input.maxLines,
            constraints = Constraints.fixedWidth(layout.size.width)
        )
    }
}

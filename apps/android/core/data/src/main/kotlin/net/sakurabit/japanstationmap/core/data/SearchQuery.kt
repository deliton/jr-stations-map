package net.sakurabit.japanstationmap.core.data

import java.text.Normalizer
import java.util.Locale

class SearchQuery(raw: String) {
    val text: String = trimmed(Normalizer.normalize(raw, Normalizer.Form.NFKC))
    val kana: String = Kana.hiragana(text)

    val match: String
        get() {
            val plain = ftsQuery(text)
            val reading = ftsQuery(kana)
            return if (plain == reading) plain else "($plain) OR ($reading)"
        }

    companion object {
        const val LIMIT = 20
        private const val ZERO_WIDTH_SPACE = '\u200B'
        private const val NEXT_LINE = '\u0085'
        private val spaces = Regex("[\\s\\p{Z}\\u0085]+")
        private val numbers = setOf(Character.DECIMAL_DIGIT_NUMBER, Character.LETTER_NUMBER, Character.OTHER_NUMBER)
            .map { it.toInt() }

        fun trimmed(text: String): String = text.trim { it.isWhitespace() || it == ZERO_WIDTH_SPACE || it == NEXT_LINE }

        fun isSearchable(text: String): Boolean =
            text.codePoints().anyMatch { Character.isAlphabetic(it) || Character.getType(it) in numbers }

        fun key(text: String): String = text.lowercase(Locale.ROOT)

        fun ftsQuery(text: String): String {
            val words = text.split(spaces).map { it.replace("\"", "") }.filter { it.isNotEmpty() }
            return if (words.isEmpty()) "\"\"" else words.joinToString(" ") { "\"$it\"*" }
        }
    }
}

package net.sakurabit.japanstationmap.core.data

import com.ibm.icu.text.Transliterator
import java.text.Normalizer
import org.junit.Assert.assertEquals
import org.junit.Test

class KanaIcuTest {
    private val icu = Transliterator.getInstance("Katakana-Hiragana")

    private fun assertSame(text: String) {
        val normal = Normalizer.normalize(text, Normalizer.Form.NFKC)
        assertEquals(normal, icu.transliterate(normal), Kana.hiragana(normal))
    }

    @Test
    fun everyLetterReadsAsItDoesOnTheIPhone() {
        for (character in '\u0020'..'\uD7FF') {
            assertSame("$character")
            assertSame("${character}ー")
        }
    }

    @Test
    fun everyNameInTheDataReadsAsItDoesOnTheIPhone() {
        val names = Bundled.ids(
            """
            SELECT name_ja FROM station UNION SELECT name_kana FROM station UNION SELECT name_ja FROM line
            UNION SELECT name_ja FROM place UNION SELECT name_formal FROM place UNION SELECT name_en FROM place
            """,
        )
        names.forEach(::assertSame)
    }
}

package net.sakurabit.japanstationmap.core.design

import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.withStyle
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class TextStyleTest {
    private fun size(style: JRTextStyle, fontScale: Float): Float = style.scale.size(style.metrics.size, fontScale)

    @Test
    fun atTheDefaultSizeEveryStyleKeepsItsDesignSize() {
        for (style in JRTextStyle.entries) {
            assertEquals(style.token, style.metrics.size, size(style, 1f), 0f)
            assertTrue(style.token, size(style, JRTextScale.ACCESSIBILITY_5) > style.metrics.size)
        }
    }

    @Test
    fun textGrowsByTheSizesMeasuredOnTheIphone() {
        val sizes =
            mapOf(
                JRTextStyle.SmallLabel to 30f,
                JRTextStyle.StatValue to 41f,
                JRTextStyle.Caption to 29f,
                JRTextStyle.Button to 33f
            )
        for ((style, expected) in sizes) {
            assertEquals(style.token, expected, size(style, JRTextScale.ACCESSIBILITY_3), 0f)
        }
    }

    @Test
    fun titlesGrowLessThanBodyText() {
        val body = JRTextScale.Body.factor(JRTextScale.ACCESSIBILITY_3)
        val title = JRTextScale.Title.factor(JRTextScale.ACCESSIBILITY_3)
        assertTrue(body > 1.5f)
        assertTrue(title > 1f)
        assertTrue(title < body)
        assertTrue(JRTextScale.Caption.factor(14 / 17f) < 1f)
    }

    @Test
    fun aSizeBetweenTwoStepsOrPastTheLastOneStillGrows() {
        val factors = listOf(0.7f, 14 / 17f, 1f, 1.1f, 1.3f, 2f, JRTextScale.ACCESSIBILITY_5, 3.5f)
        val body = factors.map { JRTextScale.Body.factor(it) }
        assertEquals(body.sorted(), body)
        assertEquals(body.size, body.distinct().size)
    }

    @Test
    fun aBlockOfTextIsAsTallAsOnTheIphone() {
        val frame = LineFrame(size = 45f, ascent = 43.6f, height = 54.46f, spacing = 27f)
        assertEquals(0, frame.total(0))
        assertEquals(55, frame.total(frame.pitch))
        assertEquals(218, frame.total(frame.pitch * 3))
        assertEquals(109, frame.total(frame.pitch * 3 / 2, scale = 0.5f))
    }

    @Test
    fun aLineMayBreakAfterAHyphenBetweenLetters() {
        assertTrue(LineBreaks.apply("Shimogyō-ku"))
        assertFalse(LineBreaks.apply("1-2"))
        assertFalse(LineBreaks.apply("CC BY-\u2060SA"))
        val text =
            buildAnnotatedString {
                append("Higashi Hongan-")
                withStyle(SpanStyle(fontWeight = FontWeight.Bold)) { append("ji") }
            }
        val broken = LineBreaks.afterHyphens(text)
        assertEquals("Higashi Hongan-\u200Bji", broken.text)
        assertTrue(broken.spanStyles.any { it.item.fontWeight == FontWeight.Bold && it.start == 16 && it.end == 18 })
        assertEquals(AnnotatedString("Kyoto"), LineBreaks.afterHyphens(AnnotatedString("Kyoto")))
    }

    @Test
    fun onlyLatinWordsAreKeptWhole() {
        assertTrue(WholeWordSize.splitsWord("Yamashina", 8))
        assertFalse(WholeWordSize.splitsWord("Kyoto Station", 6))
        assertFalse(WholeWordSize.splitsWord("Shimogyō-ku", 9))
        assertFalse(WholeWordSize.splitsWord("東小諸駅", 2))
        assertFalse(WholeWordSize.splitsWord("Kyoto", 5))
    }
}

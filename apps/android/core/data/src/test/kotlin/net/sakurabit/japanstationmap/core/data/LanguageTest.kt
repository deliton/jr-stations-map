package net.sakurabit.japanstationmap.core.data

import java.util.Locale
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class LanguageTest {
    private val kyoto = LocalizedText("京都", "Kyoto")

    @Test
    fun everyNonJapaneseLocaleReadsTheEnglishName() {
        for (tag in listOf("en", "en-US", "en-GB", "en-JP", "fr-FR", "pt-BR", "zh-Hans-CN")) {
            assertEquals(tag, "Kyoto", kyoto.resolved(Locale.forLanguageTag(tag)))
            assertEquals(tag, "京都", kyoto.counterpart(Locale.forLanguageTag(tag)))
        }
    }

    @Test
    fun japaneseLocalesReadTheJapaneseName() {
        for (tag in listOf("ja", "ja-JP", "ja-US")) {
            assertEquals(tag, "京都", kyoto.resolved(Locale.forLanguageTag(tag)))
            assertEquals(tag, "Kyoto", kyoto.counterpart(Locale.forLanguageTag(tag)))
        }
    }

    @Test
    fun formattersFollowTheLanguageTheAppShowsAndKeepTheRegion() {
        assertEquals("en-DE", AppLanguage.locale(listOf(Locale.GERMANY)).toLanguageTag())
        assertEquals("ja-JP", AppLanguage.locale(listOf(Locale.JAPAN)).toLanguageTag())
        assertEquals("ja-BR", AppLanguage.locale(listOf(Locale.forLanguageTag("pt-BR"), Locale.JAPAN)).toLanguageTag())
        assertEquals("en", AppLanguage.locale(emptyList()).toLanguageTag())
    }

    @Test
    fun aMissingTextFallsBackToTheOtherLanguage() {
        assertEquals(LocalizedText("京都", "京都"), LocalizedText.of("京都", null))
        assertEquals(LocalizedText("京都", "京都"), LocalizedText.of("京都", ""))
        assertEquals(kyoto, LocalizedText.either("京都", "Kyoto"))
        assertEquals(LocalizedText("Kyoto", "Kyoto"), LocalizedText.either("", "Kyoto"))
        assertEquals(LocalizedText("京都", "京都"), LocalizedText.either("京都", null))
        assertNull(LocalizedText.either("", null))
    }

    @Test
    fun theWordStationIsLeftOutOfAName() {
        assertEquals(kyoto, LocalizedText("京都駅", "Kyoto Station").withoutStation)
        assertEquals(LocalizedText("駅", " Station"), LocalizedText("駅", " Station").withoutStation)
        assertEquals(kyoto, kyoto.withoutStation)
    }

    @Test
    fun distancesKnowHowTheyAreTravelled() {
        assertTrue(TravelDistance.Stops(2).isRide && !TravelDistance.Stops(2).isFerry)
        assertTrue(TravelDistance.Ferry(10).isFerry && !TravelDistance.Ferry(10).isRide)
        assertTrue(!TravelDistance.InStation.isRide && !TravelDistance.Walk(3).isFerry)
    }

    @Test
    fun aSpanOfYearsWithoutAnEndIsASingleYear() {
        assertEquals(YearSpan(1889, null), YearSpan(1889))
        assertTrue(YearSpan(1889) != YearSpan(1889, 1930))
    }
}

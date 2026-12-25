package net.sakurabit.japanstationmap.feature.station

import net.sakurabit.japanstationmap.core.data.HistoryEvent
import net.sakurabit.japanstationmap.core.data.HistorySample
import net.sakurabit.japanstationmap.core.data.LocalizedText
import net.sakurabit.japanstationmap.core.data.StationHistory
import net.sakurabit.japanstationmap.core.data.StationSample
import net.sakurabit.japanstationmap.core.data.StationStory
import net.sakurabit.japanstationmap.core.data.TownHistory
import net.sakurabit.japanstationmap.core.data.YearSpan
import net.sakurabit.japanstationmap.core.design.HistoryMoments
import net.sakurabit.japanstationmap.core.design.PresentMoment
import net.sakurabit.japanstationmap.core.design.TimelineEvent
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class HistoryPageTest {
    private val page = HistoryPage.of(HistorySample.kyoto)

    private fun history(years: List<Int>, today: LocalizedText? = null): StationHistory {
        val events = years.map { HistoryEvent(it, LocalizedText("${it}の出来事", "Event of $it"), sourceId = "S1") }
        val story = today?.let { StationStory(title = null, intro = null, today = it) }
        return StationHistory(events, emptyList(), emptyList(), town = null, story = story)
    }

    @Test
    fun aHighlightThatStartsWithAYearIsDated() {
        assertEquals(1934, HistoryPage.leadingYear("1934年、室戸台風で区役所が倒壊した。"))
        assertEquals(794, HistoryPage.leadingYear("794年に都が移る。"))
        assertEquals(1945, HistoryPage.leadingYear("1945年8月9日、空襲を受ける。"))
    }

    @Test
    fun otherHighlightsHaveNoYear() {
        listOf("平安時代末期に下辺と呼ばれた。", "12年間続いた。", "２０２０年に開業。", "19340年", "1934", "")
            .forEach { assertNull(it, HistoryPage.leadingYear(it)) }
    }

    @Test
    fun theTimelineMixesStationAndCityEventsByYear() {
        assertEquals(listOf(1877, 1889, 1934, 1964, 1997), page.events.map { it.years.start })
        assertTrue(page.events[2].text.japanese.startsWith("1934年"))
        assertTrue(page.hasTimeline)
    }

    @Test
    fun aStationEventComesBeforeACityEventOfTheSameYear() {
        val station = listOf(HistoryEvent(1889, LocalizedText("駅", "Station"), sourceId = "S1"))
        val town = listOf(TimelineEvent(YearSpan(1889), LocalizedText("町", "Town")))
        assertEquals(listOf("駅", "町"), HistoryPage.timeline(station, town).map { it.text.japanese })
    }

    @Test
    fun undatedHighlightsBecomeCuriosities() {
        assertEquals(listOf(0, 2), page.curiosities.map { it.id })
        assertEquals("The lower side of the capital", page.curiosities.first().title?.english)
        assertNull(page.curiosities.last().title)
    }

    @Test
    fun thePageCreditsTheStationArticleAndTheCitedTownArticles() {
        assertEquals(listOf("京都駅", "下京区"), HistoryPage.sources(HistorySample.kyoto).map { it.title })
        val uncited = TownHistory("t", StationSample.town.name, emptyList(), emptyList(), listOf(StationSample.source))
        val history = StationHistory(emptyList(), emptyList(), emptyList(), town = uncited)
        assertTrue(HistoryPage.sources(history).isEmpty())
        assertEquals(listOf(HistorySample.stationSource), HistoryPage.sources(HistorySample.plain))
    }

    @Test
    fun missingPartsLeaveTheirSectionsOut() {
        val plain = HistoryPage.of(HistorySample.plain)
        assertNull(plain.today)
        assertTrue(plain.glossary.isEmpty())
        assertTrue(plain.curiosities.isEmpty())
        assertEquals(3, plain.events.size)
        assertFalse(HistoryPage.of(HistorySample.empty).hasTimeline)
        assertTrue(HistorySample.empty.isEmpty)
    }

    @Test
    fun glossaryTermsKeepTheirExplanation() {
        assertEquals(listOf("下京", "町家"), page.glossary.map { it.term.japanese })
        assertTrue(page.glossary.first().definition.english.startsWith("The lower city"))
        assertEquals("町家", page.glossary.last().term.english)
    }

    @Test
    fun theTodayTextClosesTheTimelineAndEveryEventStays() {
        val moments = page.timeline(isJapanese = false, year = 2026)
        assertEquals(listOf(1877, 1889, 1934, 1964, 1997), moments.past.map { it.years.start })
        assertEquals(PresentMoment.Today(checkNotNull(HistorySample.story.today)), moments.present)
        assertTrue(moments.upcoming.isEmpty())
    }

    @Test
    fun withoutATodayTextTheLatestEventMovesIntoTheCardWithItsYear() {
        val page = HistoryPage.of(history(listOf(1912, 1987, 2005)))
        val moments = page.timeline(isJapanese = false, year = 2026)
        assertEquals(listOf(1912, 1987), moments.past.map { it.years.start })
        assertEquals(PresentMoment.Latest(page.events[2]), moments.present)
    }

    @Test
    fun aPlannedEventIsNeverThePresent() {
        val moments = HistoryPage.of(history(listOf(1912, 2024, 2027))).timeline(isJapanese = true, year = 2026)
        assertEquals(listOf(1912), moments.past.map { it.years.start })
        assertEquals("2024の出来事", moments.present?.text?.japanese)
        assertEquals(listOf(2027), moments.upcoming.map { it.years.start })
    }

    @Test
    fun aTodayTextThatIsOnlyInJapaneseIsNotShownInEnglish() {
        val today = LocalizedText("現在の駅舎", "現在の駅舎")
        val page = HistoryPage.of(history(listOf(1912, 2005), today))
        assertEquals(PresentMoment.Today(today), page.timeline(isJapanese = true, year = 2026).present)
        assertTrue(page.timeline(isJapanese = false, year = 2026).present is PresentMoment.Latest)
        val alone = HistoryPage.of(history(emptyList(), today))
        assertEquals(PresentMoment.Today(today), alone.timeline(isJapanese = false, year = 2026).present)
    }

    @Test
    fun aHistoryWithNoDatesHasNoCard() {
        val moments = HistoryPage.of(HistorySample.empty).timeline(isJapanese = false)
        assertEquals(HistoryMoments(past = emptyList(), present = null), moments)
        assertTrue(HistoryPage.currentYear() >= 2026)
    }
}

class HistoryHeaderTest {
    @Test
    fun theHeaderUsesTheStoryAndNamesTheStation() {
        val header = HistoryHeader.of(HistorySample.story, StationSample.kyoto)
        assertEquals(LocalizedText("京都駅周辺", "Around Kyōto Station"), header.kicker)
        assertEquals("Twelve centuries south of the palace", header.title.english)
        assertTrue(header.intro.english.startsWith("The station sits near"))
    }

    @Test
    fun withoutAStoryTheHeaderShowsTheStationAndItsDescription() {
        val header = HistoryHeader.of(null, StationSample.kyoto)
        assertEquals(LocalizedText("京都市下京区", "Shimogyō-ku, Kyoto"), header.kicker)
        assertEquals(StationSample.kyotoSummary.name, header.title)
        assertEquals(StationSample.kyoto.about, header.intro)
        val bare = HistoryHeader.of(null, StationSample.bare)
        assertEquals("Some Station", bare.title.english)
        assertTrue(bare.intro.japanese.isEmpty())
    }

    @Test
    fun aStoryWithoutItsEnglishKeepsEachLanguageWhole() {
        val story = StationStory(
            title = LocalizedText("宿場の歴史", "宿場の歴史"),
            intro = LocalizedText("宿場町として栄えた。", "宿場町として栄えた。"),
            today = null,
        )
        val header = HistoryHeader.of(story, StationSample.kyoto)
        assertEquals(LocalizedText("京都駅周辺", "Shimogyō-ku, Kyoto"), header.kicker)
        assertEquals(LocalizedText("宿場の歴史", "Kyōto Station"), header.title)
        assertEquals("宿場町として栄えた。", header.intro.japanese)
        assertEquals("Kyōto Station is a station in Shimogyō-ku, Kyoto.", header.intro.english)
    }
}

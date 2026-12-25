package net.sakurabit.japanstationmap.feature.station

import net.sakurabit.japanstationmap.core.data.GlossaryEntry
import net.sakurabit.japanstationmap.core.data.HistoryEvent
import net.sakurabit.japanstationmap.core.data.LocalizedText
import net.sakurabit.japanstationmap.core.data.StationHistory
import net.sakurabit.japanstationmap.core.data.TextSource
import net.sakurabit.japanstationmap.core.data.TownHistory
import net.sakurabit.japanstationmap.core.data.YearSpan
import net.sakurabit.japanstationmap.core.design.GlossaryTerm
import net.sakurabit.japanstationmap.core.design.HistoryMoments
import net.sakurabit.japanstationmap.core.design.PresentMoment
import net.sakurabit.japanstationmap.core.design.TimelineEvent
import java.time.Year

data class Curiosity(val id: Int, val title: LocalizedText?, val text: LocalizedText)

data class TownFacts(val dated: List<TimelineEvent>, val undated: List<Curiosity>)

data class HistoryPage(
    val events: List<TimelineEvent>,
    val today: LocalizedText?,
    val glossary: List<GlossaryTerm>,
    val curiosities: List<Curiosity>,
) {
    val hasTimeline: Boolean get() = events.isNotEmpty() || today != null

    fun timeline(isJapanese: Boolean, year: Int = currentYear()): HistoryMoments {
        val (past, upcoming) = events.partition { it.years.start <= year }
        if (today != null && (past.isEmpty() || today.isWritten(isJapanese))) {
            return HistoryMoments(past = past, present = PresentMoment.Today(today), upcoming = upcoming)
        }
        return HistoryMoments(
            past = past.dropLast(1),
            present = past.lastOrNull()?.let(PresentMoment::Latest),
            upcoming = upcoming,
        )
    }

    companion object {
        private val yearLengths = 3..4

        fun of(history: StationHistory): HistoryPage {
            val town = townFacts(history.town)
            return HistoryPage(
                events = timeline(station = history.events, town = town.dated),
                today = history.story?.today,
                glossary = history.glossary.map(::term),
                curiosities = town.undated,
            )
        }

        fun currentYear(): Int = Year.now().value

        fun timeline(station: List<HistoryEvent>, town: List<TimelineEvent>): List<TimelineEvent> =
            (station.map(::dated) + town).sortedBy { it.years.start }

        fun sources(history: StationHistory): List<TextSource> {
            val town = history.town ?: return history.sources
            val cited = town.events.map { it.sourceId } + town.highlights.map { it.sourceId }
            return history.sources + town.sources.filter { it.id in cited }
        }

        fun townFacts(town: TownHistory?): TownFacts {
            if (town == null) return TownFacts(emptyList(), emptyList())
            val dated = town.events.map(::dated).toMutableList()
            val undated = mutableListOf<Curiosity>()
            town.highlights.forEachIndexed { index, highlight ->
                val year = leadingYear(highlight.text.japanese)
                if (year == null) {
                    undated.add(Curiosity(index, highlight.title, highlight.text))
                } else {
                    dated.add(TimelineEvent(YearSpan(year), highlight.text))
                }
            }
            return TownFacts(dated, undated)
        }

        fun leadingYear(text: String): Int? {
            val digits = text.takeWhile { it in '0'..'9' }
            val isYear = digits.length in yearLengths && text.getOrNull(digits.length) == '年'
            return if (isYear) digits.toInt() else null
        }

        fun term(entry: GlossaryEntry): GlossaryTerm = GlossaryTerm(entry.term, entry.explanation)

        private fun dated(event: HistoryEvent) = TimelineEvent(YearSpan(event.year), event.text)
    }
}

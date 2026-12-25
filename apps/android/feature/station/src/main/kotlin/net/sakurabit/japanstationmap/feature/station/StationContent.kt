package net.sakurabit.japanstationmap.feature.station

import net.sakurabit.japanstationmap.core.data.PlaceSummary
import net.sakurabit.japanstationmap.core.data.StationDetail
import net.sakurabit.japanstationmap.core.data.StationHistory
import net.sakurabit.japanstationmap.core.data.StationStore
import net.sakurabit.japanstationmap.core.data.TownFact
import net.sakurabit.japanstationmap.core.design.ScreenCredits
import net.sakurabit.japanstationmap.core.design.Segment

enum class StationSection(val segment: Segment) {
    Overview(Segment.overview),
    History(Segment.history),
    Explore(Segment.explore)
    ;

    companion object {
        fun of(id: String): StationSection = entries.first { it.segment.id == id }
    }
}

data class StationContent(
    val detail: StationDetail,
    val lines: List<StationLineItem>,
    val fact: TownFact?,
    val history: StationHistory,
    val places: List<PlaceSummary>,
    val tracks: List<StationTrack> = emptyList()
) {
    val hasPlaces: Boolean get() = places.isNotEmpty()

    val hasHistory: Boolean get() = !history.isEmpty

    val sections: List<StationSection>
        get() = StationSection.entries.filter { hasHistory || it != StationSection.History }

    val ownLineCount: Int
        get() {
            val own = detail.lines.map { it.id }.toSet()
            return lines.count { it.id in own }
        }

    fun credits(section: StationSection): ScreenCredits = when (section) {
        StationSection.History -> ScreenCredits.of(sources = HistoryPage.sources(history))

        StationSection.Explore -> ScreenCredits.of(places = places, lineShapes = tracks.isNotEmpty()).withBaseMap()

        StationSection.Overview -> {
            val about = if (detail.about == null) emptyList() else history.sources
            ScreenCredits.of(photos = detail.photos, sources = about + listOfNotNull(fact?.source))
        }
    }

    fun arriving(departure: StationDeparture): StationContent {
        val line = departure.line.copy(stretch = departure.line.stretch.landed())
        val isHere = lines.any { it.id == line.id }
        val arrived = if (isHere) {
            lines.map { if (it.id == line.id) line else it }
        } else {
            val place = minOf(departure.place, lines.size)
            lines.take(place) + line + lines.drop(place)
        }
        return copy(lines = arrived, tracks = emptyList())
    }

    companion object {
        suspend fun load(id: String, store: StationStore?): StationContent? {
            val detail = store?.station(id) ?: return null
            val history = store.history(id)
            return StationContent(
                detail = detail,
                lines = lineItems(detail, store),
                fact = TownFact.of(history.town),
                history = history,
                places = store.places(id),
                tracks = StationTracks.load(detail, store)
            )
        }

        suspend fun lineItems(detail: StationDetail, store: StationStore): List<StationLineItem> =
            detail.lines.mapNotNull { store.line(it.id) }.mapNotNull { StationLineItem.of(it, detail.id) }
    }
}

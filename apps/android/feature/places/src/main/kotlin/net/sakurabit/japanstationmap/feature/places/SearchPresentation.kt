package net.sakurabit.japanstationmap.feature.places

import net.sakurabit.japanstationmap.core.data.LineSummary
import net.sakurabit.japanstationmap.core.data.LocalizedText
import net.sakurabit.japanstationmap.core.data.PlaceKind
import net.sakurabit.japanstationmap.core.data.PlaceSearchHit
import net.sakurabit.japanstationmap.core.data.SearchResults
import net.sakurabit.japanstationmap.core.data.StationSummary
import net.sakurabit.japanstationmap.core.design.RailLine
import net.sakurabit.japanstationmap.core.design.ScreenCredits
import net.sakurabit.japanstationmap.core.design.SearchGroup
import net.sakurabit.japanstationmap.core.design.SearchResult
import net.sakurabit.japanstationmap.core.design.SearchTile
import net.sakurabit.japanstationmap.core.design.icon
import net.sakurabit.japanstationmap.core.location.UserFix
import net.sakurabit.japanstationmap.core.location.userDistance

object SearchMeta {
    private const val SHOWN_LINES = 3

    fun lines(lines: List<LineSummary>): LocalizedText? {
        if (lines.isEmpty()) return null
        val rest = lines.size - SHOWN_LINES
        val more = if (rest > 0) LocalizedText("ほか${rest}路線", "$rest more") else null
        return PlaceFacts.joined(lines.take(SHOWN_LINES).map { it.name } + listOfNotNull(more))
    }

    fun credits(results: SearchResults): ScreenCredits = ScreenCredits.of(
        openStreetMap = results.places.any { it.id.startsWith(ScreenCredits.OPEN_STREET_MAP_PREFIX) },
    )

    fun category(data: String): LocalizedText = when (data) {
        "view" -> LocalizedText("展望", "View")
        "food" -> LocalizedText("グルメ", "Food")
        "museum" -> LocalizedText("博物館", "Museum")
        "shrine" -> LocalizedText("神社", "Shrine")
        "castle" -> LocalizedText("城", "Castle")
        "garden" -> LocalizedText("庭園", "Garden")
        else -> LocalizedText("寺院", "Temple")
    }

    fun place(hit: PlaceSearchHit): LocalizedText =
        PlaceFacts.joined(listOfNotNull(category(hit.category), hit.city))
}

data class SearchTitles(val stations: String, val lines: String, val places: String)

object SearchFindings {
    fun station(
        station: StationSummary,
        lines: List<LineSummary> = emptyList(),
        fix: UserFix? = null,
    ): SearchResult = SearchResult(
        id = "station/${station.id}",
        name = station.name,
        meta = SearchMeta.lines(lines) ?: station.city ?: LocalizedText("JRの駅", "JR station"),
        tile = SearchTile.Station,
        lines = RailLine.chips(lines),
        trailing = userDistance(fix, station.coordinate),
    )

    fun line(line: LineSummary): SearchResult =
        SearchResult("line/${line.id}", line.name, line.direction, SearchTile.Line(RailLine.of(line)))

    fun place(place: PlaceSearchHit, fix: UserFix? = null): SearchResult {
        val kind = PlaceKind.of(place.category)
        return SearchResult(
            id = "place/${place.id}",
            name = place.name,
            meta = SearchMeta.place(place),
            tile = SearchTile.Place(kind.category.icon, kind.layer),
            trailing = userDistance(fix, place.coordinate),
        )
    }

    fun groups(results: SearchResults, titles: SearchTitles, fix: UserFix? = null): List<SearchGroup> = listOf(
        SearchGroup(
            id = "stations",
            title = titles.stations,
            results = results.stations.map { station(it, results.stationLines[it.id].orEmpty(), fix) },
        ),
        SearchGroup("lines", titles.lines, results.lines.map(::line)),
        SearchGroup("places", titles.places, results.places.map { place(it, fix) }),
    ).filter { it.results.isNotEmpty() }
}

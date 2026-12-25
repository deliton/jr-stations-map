package net.sakurabit.japanstationmap.feature.places

import net.sakurabit.japanstationmap.core.data.LocalizedText
import net.sakurabit.japanstationmap.core.data.PlaceKind
import net.sakurabit.japanstationmap.core.data.PlaceSummary
import net.sakurabit.japanstationmap.core.data.TravelDistance
import net.sakurabit.japanstationmap.core.design.Place
import net.sakurabit.japanstationmap.core.design.PlaceFilter

data class ExploreCatalog(val places: List<Place>) {
    val filters: List<PlaceFilter>
        get() {
            val present = PlaceFilter.entries.filter { filter ->
                filter != PlaceFilter.All && places.any { filter.matches(it.category) }
            }
            return if (present.size > 1) listOf(PlaceFilter.All) + present else emptyList()
        }

    fun places(filter: PlaceFilter): List<Place> = places.filter { filter.matches(it.category) }

    companion object {
        fun of(places: List<PlaceSummary>): ExploreCatalog = ExploreCatalog(places.map(::place))

        fun place(summary: PlaceSummary): Place = Place(
            id = summary.id,
            name = summary.name,
            category = PlaceKind.of(summary.category).category,
            distances = distances(summary),
            note = note(summary),
            photo = summary.photo,
        )

        fun distances(summary: PlaceSummary): List<TravelDistance> {
            val stops = summary.stops
            val ferry = summary.ferryMinutes
            return when {
                stops != null -> listOf(TravelDistance.Stops(stops))
                ferry != null -> listOf(TravelDistance.Ferry(ferry))
                else -> listOf(
                    TravelDistance.Walk(summary.walkMinutes),
                    TravelDistance.Meters(summary.meters.toDouble()),
                )
            }
        }

        fun note(summary: PlaceSummary): LocalizedText? {
            val via = summary.via ?: return null
            if (summary.stops == null) return null
            return LocalizedText(
                japanese = "${via.japanese}から徒歩${summary.walkMinutes}分",
                english = "${summary.walkMinutes} min walk from ${via.english}",
            )
        }
    }
}

package net.sakurabit.japanstationmap.feature.map

import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableDoubleStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import kotlinx.coroutines.CoroutineDispatcher
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.LineDetail
import net.sakurabit.japanstationmap.core.data.MapPlaceRecord
import net.sakurabit.japanstationmap.core.data.MapRegion
import net.sakurabit.japanstationmap.core.data.PlanePoint
import net.sakurabit.japanstationmap.core.data.StationArea
import net.sakurabit.japanstationmap.core.data.StationDensity
import net.sakurabit.japanstationmap.core.data.StationLanguage
import net.sakurabit.japanstationmap.core.data.StationMapStore
import net.sakurabit.japanstationmap.core.data.StationRecord
import net.sakurabit.japanstationmap.core.design.StationHubLabelFrame
import kotlin.math.abs
import kotlin.math.max

class StationMapModel(
    private val store: StationMapStore?,
    private val language: StationLanguage,
    private val worker: CoroutineDispatcher = Dispatchers.Default,
) {
    var stations by mutableStateOf(emptyList<StationRecord>())
        private set
    var lines by mutableStateOf(emptyList<ShadedLine>())
        private set
    var express by mutableStateOf(emptyList<ExpressPath>())
        private set
    var showsLinks by mutableStateOf(false)
        private set
    var weight by mutableStateOf(LineWeight.opening)
        private set
    var status by mutableStateOf<MapStatus>(if (store == null) MapStatus.Missing else MapStatus.Loading)
        private set
    var heading by mutableDoubleStateOf(0.0)
    private var shownScale by mutableDoubleStateOf(0.0)
    private var shelf = LineShelf()
    private var known = emptyMap<String, ShadedLine>()
    private var ranked = emptyList<StationRecord>()
    private var requests = 0

    private class Page(
        val ranked: List<StationRecord>,
        val shelf: LineShelf,
    )

    suspend fun show(
        region: MapRegion,
        scale: Double = levelScale(region),
    ) {
        val store = store ?: return
        requests += 1
        val request = requests
        val page = reading { read(store, region, scale) }
        if (request != requests) return
        if (page == null) return fail()
        ranked = page.ranked
        known = known + page.shelf.laned.ifEmpty { page.shelf.lines }.associateBy { it.id }
        shownScale = scale
        weigh(region)
        val around = around(region)
        stations = spaced(ranked.filter { it.place in around }, scale)
        status = MapStatus.describe(count(stations, region), count(ranked, region))
        draw(page.shelf)
        showsLinks = LineDetail.fitting(region) == LineDetail.Near
    }

    private suspend fun read(
        store: StationMapStore,
        region: MapRegion,
        scale: Double,
    ): Page {
        val detail = LineDetail.fitting(region)
        val all = ranked.ifEmpty { store.stations(language) }
        val found = store.linePaths(detail, around(region), known.mapValues { it.value.path })
        val filled =
            withContext(worker) {
                shelf.holding(found, detail, known).spreading(scale, region.center.latitude, isNew = true)
            }
        return Page(all, filled)
    }

    private fun fail() {
        stations = emptyList()
        draw(LineShelf())
        showsLinks = false
        status = MapStatus.Unreadable
    }

    suspend fun follow(
        region: MapRegion,
        scale: Double = levelScale(region),
    ) {
        thin(region, scale)
        if (LineDetail.fitting(region) != LineDetail.Near) showsLinks = false
        val before = shelf
        val after = withContext(worker) { before.spreading(scale, region.center.latitude) }
        if (after != before && before === shelf) draw(after)
    }

    fun thin(
        region: MapRegion,
        scale: Double = levelScale(region),
    ) {
        if (scale * StationDensity.step >= shownScale) return
        shownScale = scale
        weigh(region)
        stations = spaced(stations, scale)
    }

    private fun draw(next: LineShelf) {
        shelf = next
        lines = next.lines
        express = ExpressPath.unshared(next.lines.map { it.path })
    }

    private fun weigh(region: MapRegion) {
        weight = LineWeight.at(shownScale, region.center.latitude)
    }

    fun pins(kept: Set<String>): List<StationRecord> {
        val missing = kept - stations.map { it.id }.toSet()
        if (missing.isEmpty()) return stations
        val added = ranked.filter { it.id in missing }
        return stations.filter { it.id in kept || isClear(it, added, shownScale) } + added
    }

    fun marks(
        kept: Set<String>,
        selected: SelectedStation?,
        places: List<MapPlaceRecord> = emptyList(),
        user: Coordinate? = null,
    ): MapMarks {
        val shown = pins(kept)
        val layout = TagLayout(shownScale, heading, selected?.id, weight.dot, places.map { it.coordinate })
        return MapMarks(
            stations = shown,
            selected = selected,
            tagged = layout.sides(tagged(shown, selected?.id)),
            dot = weight.dot,
            labelIsAbove = crowdsLabel(selected, kept, user),
            places = places,
            user = user,
        )
    }

    private fun tagged(
        pins: List<StationRecord>,
        selectedId: String?,
    ): List<StationRecord> {
        val stops = pins.filter { it.isShinkansenStop }
        val chosen = stops.filter { it.id == selectedId }
        val others =
            stops.filter { station ->
                station.tagClearance * shownScale >= StationDensity.TAG_SPACING &&
                    isClear(station, chosen, shownScale, StationDensity.TAG_SPACING)
            }
        return chosen + others
    }

    fun crowdsLabel(
        hub: SelectedStation?,
        kept: Set<String>,
        user: Coordinate? = null,
    ): Boolean {
        if (hub == null) return false
        val middle = spot(hub.coordinate)
        val label = HubBox.label(StationHubLabelFrame.width(hub.name), above = false)
        val covers = { place: Coordinate, reach: Double -> label.inset(-reach).holds(screenOffset(place, middle)) }
        return (user != null && covers(user, MapMarks.USER_RADIUS)) ||
            pins(kept).any { it.id != hub.id && covers(it.place, weight.dot / 2 - 2) }
    }

    fun station(
        at: PlanePoint,
        from: Coordinate,
        kept: Set<String>,
    ): StationRecord? {
        val middle = spot(from)
        return pins(kept)
            .map { it to screenOffset(it.place, middle) - at }
            .filter { (_, away) -> max(abs(away.x), abs(away.y)) <= MapSize.HIT / 2 }
            .minByOrNull { (_, away) -> away.length }
            ?.first
    }

    private fun screenOffset(
        place: Coordinate,
        middle: PlanePoint,
    ): PlanePoint = StationDensity.turned((spot(place) - middle) * shownScale, heading)

    fun links(kept: Set<String>): List<StationRecord> =
        if (showsLinks) pins(kept).filter { it.link.isNotEmpty() } else emptyList()

    companion object {
        fun levelScale(region: MapRegion): Double = StationDensity.scale(region, StationMapDefaults.size.width)

        fun spaced(
            stations: List<StationRecord>,
            scale: Double,
        ): List<StationRecord> = stations.filter { it.clearance * scale >= StationDensity.SPACING }

        fun isClear(
            station: StationRecord,
            others: List<StationRecord>,
            scale: Double,
            spacing: Double = StationDensity.SPACING,
        ): Boolean = others.all { StationDensity.distance(station.place, it.place) * scale >= spacing }

        private fun around(region: MapRegion): StationArea = StationArea(region).widened(StationMapDefaults.MARGIN)

        private fun count(
            stations: List<StationRecord>,
            region: MapRegion,
        ): Int = StationArea(region).let { area -> stations.count { it.place in area } }
    }
}

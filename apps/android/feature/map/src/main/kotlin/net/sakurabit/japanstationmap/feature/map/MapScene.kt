package net.sakurabit.japanstationmap.feature.map

import androidx.compose.runtime.derivedStateOf
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.LineDetail
import net.sakurabit.japanstationmap.core.data.MapRegion
import net.sakurabit.japanstationmap.core.data.PlanePoint
import net.sakurabit.japanstationmap.core.data.PlaneSize
import net.sakurabit.japanstationmap.core.data.StationArea
import net.sakurabit.japanstationmap.core.data.StationMapStore
import net.sakurabit.japanstationmap.core.data.StationLanguage
import net.sakurabit.japanstationmap.core.data.StationStore
import net.sakurabit.japanstationmap.core.design.MapLayer
import net.sakurabit.japanstationmap.core.location.LocationModel
import kotlin.math.abs
import kotlin.math.max

data class MapWindow(
    val size: PlaneSize,
    val left: Double = 0.0,
    val top: Double = 0.0,
    val right: Double = 0.0,
    val bottom: Double = 0.0,
) {
    val open: PlaneSize
        get() = PlaneSize(max(size.width - left - right, 1.0), max(size.height - top - bottom, 1.0))
    val focus: PlanePoint
        get() = PlanePoint(left + open.width / 2, top + open.height / 2)
    val isReady: Boolean
        get() = size.width > 0 && size.height > 0 && top > 0 && bottom > 0
}

class MapStores(
    val map: StationMapStore?,
    val stations: StationStore?,
)

class MapScene(
    stores: MapStores,
    language: StationLanguage,
    val location: LocationModel?,
) {
    val store = stores.stations
    val map = StationMapModel(stores.map, language)
    val picker = MapSelectionModel(stores.stations)
    val locator = MapLocator()
    val motion = ShinkansenMotion()
    val ruler = MapRuler()
    var showsStations by mutableStateOf(true)
    var window by mutableStateOf(MapWindow(StationMapDefaults.size))
    var sight by mutableStateOf<MapSight?>(null)
        private set
    var settled by mutableStateOf<MapSight?>(null)
        private set
    val places: MapPlacesModel get() = picker.places
    private var tilted: Projection? = null

    val kept: Set<String> by derivedStateOf { setOfNotNull(picker.selectedId, picker.selection?.detail?.id) }

    val marks: MapMarks by derivedStateOf {
        if (showsStations) {
            map.marks(kept, picker.marked, places.pins, user)
        } else {
            MapMarks(emptyList(), selected = null, tagged = emptyMap(), dot = map.weight.dot, places = places.pins)
        }
    }

    val links by derivedStateOf { if (showsStations) map.links(kept) else emptyList() }

    private val user: Coordinate? get() = location?.fix?.spot

    val layers: Set<MapLayer>
        get() =
            setOfNotNull(
                MapLayer.Stations.takeIf { showsStations },
                MapLayer.History.takeIf { places.showsHistory },
                MapLayer.Sights.takeIf { places.showsSights },
            )

    fun show(
        layer: MapLayer,
        isOn: Boolean,
    ) {
        when (layer) {
            MapLayer.Stations -> showsStations = isOn
            MapLayer.History -> places.showsHistory = isOn
            MapLayer.Sights -> places.showsSights = isOn
        }
    }

    fun project(
        place: Coordinate,
        sight: MapSight? = this.sight,
    ): PlanePoint? {
        if (sight == null) return null
        return tilted?.invoke(place) ?: (FlatMap(sight).place(place) + window.focus)
    }

    fun follow(
        next: MapSight,
        tilted: Projection?,
    ) {
        ruler.follow(sight, next)
        this.tilted = tilted
        sight = next
        motion.follow(map.express) { frame(next) }
        places.follow(::project)
    }

    suspend fun follow(next: MapSight) = map.follow(next.region(window.open), next.scale)

    suspend fun settle(next: MapSight) {
        settled = next
        map.heading = next.heading
        val region = next.region(window.open)
        map.show(region, next.scale)
        showMotion()
        picker.start(next.center)
        loadPlaces(region)
    }

    fun showMotion() {
        val sight = sight ?: return
        motion.fit(PlaneBox(0.0, 0.0, window.size.width, window.size.height))
        motion.show(map.express, LineDetail.fitting(sight.region(window.open))) { frame(sight) }
    }

    private suspend fun loadPlaces(region: MapRegion) {
        places.load(if (map.status.showsPlaces) StationArea(region) else null)
        arrange()
    }

    fun arrange() {
        val sight = settled?.takeIf { it.pitch < 1 } ?: return
        val marks = marks
        places.arrange(
            PinSurroundings(
                stations = marks.stations.map { it.place },
                hub = if (showsStations) picker.marked?.coordinate else null,
                labelIsAbove = marks.labelIsAbove,
                space = if (showsStations) marks.hubSpace else HubSpace(),
            ),
        ) { FlatMap(sight).place(it).takeIf { spot -> isNear(spot) } }
    }

    private fun isNear(spot: PlanePoint): Boolean = abs(spot.x) <= FAR && abs(spot.y) <= FAR

    private fun frame(sight: MapSight): MapFrame? {
        if (sight.pitch >= 1) return null
        val flat = FlatMap(sight)
        return MapFrame.around(motion.middle) { flat.coordinate(it - window.focus) }
    }

    private companion object {
        const val FAR = 10_000.0
    }
}

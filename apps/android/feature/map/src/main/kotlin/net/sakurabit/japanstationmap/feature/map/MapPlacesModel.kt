package net.sakurabit.japanstationmap.feature.map

import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.MapPlaceRecord
import net.sakurabit.japanstationmap.core.data.PinLayer
import net.sakurabit.japanstationmap.core.data.PlanePoint
import net.sakurabit.japanstationmap.core.data.StationArea
import net.sakurabit.japanstationmap.core.data.StationStore

typealias Projection = (Coordinate) -> PlanePoint?

data class PinSurroundings(
    val stations: List<Coordinate> = emptyList(),
    val hub: Coordinate? = null,
    val labelIsAbove: Boolean = false,
    val space: HubSpace = HubSpace(),
)

class MapPlacesModel(
    private var store: StationStore?,
) {
    private var area: StationArea? = null
    private var found = emptyMap<PinLayer, List<MapPlaceRecord>>()
    private var requests = 0
    var pins by mutableStateOf(emptyList<MapPlaceRecord>())
        private set
    var selected by mutableStateOf<MapPlaceRecord?>(null)
        private set
    var calloutTip by mutableStateOf<PlanePoint?>(null)
        private set
    var showsHistory by mutableStateOf(true)
    var showsSights by mutableStateOf(true)

    val layers: Set<PinLayer>
        get() =
            setOfNotNull(
                PinLayer.History.takeIf { showsHistory },
                PinLayer.Sights.takeIf { showsSights },
            )

    fun attach(store: StationStore?) {
        if (this.store == null) this.store = store
    }

    suspend fun load(area: StationArea?) {
        requests += 1
        val request = requests
        val places = fetch(area)
        if (request != requests) return
        this.area = area
        found = places
    }

    fun arrange(
        around: PinSurroundings,
        project: Projection,
    ) {
        val layout =
            MapPinLayout(
                stations = around.stations.mapNotNull(project),
                hub = around.hub?.let(project),
                labelIsAbove = around.labelIsAbove,
                raisedLabel = around.space.raisedLabel?.placed(project),
                tagSides = around.space.tagSides.mapNotNull { it.placed(project) },
            )
        pins = layout.fitting(ranked, project)
        if (selected !in pins) deselect()
    }

    fun follow(project: Projection) {
        calloutTip = selected?.let { project(it.coordinate) }
    }

    fun toggle(
        id: String,
        project: Projection,
    ) {
        selected = if (selected?.id == id) null else pins.firstOrNull { it.id == id }
        follow(project)
    }

    fun deselect() {
        selected = null
        calloutTip = null
    }

    private val ranked: List<MapPlaceRecord>
        get() {
            val others = MapPinLayout.alternating(shown(PinLayer.History), shown(PinLayer.Sights))
            val kept = selected?.takeIf { it.kind.layer in layers && area?.contains(it.coordinate) == true }
            return if (kept == null) others else listOf(kept) + others.filter { it.id != kept.id }
        }

    private fun shown(layer: PinLayer): List<MapPlaceRecord> = if (layer in layers) found[layer].orEmpty() else emptyList()

    private suspend fun fetch(area: StationArea?): Map<PinLayer, List<MapPlaceRecord>> {
        val store = store
        if (area == null || store == null) return emptyMap()
        return PinLayer.entries.associateWith { layer ->
            reading { store.mapPlaces(layer, area, CANDIDATES) }.orEmpty()
        }
    }

    companion object {
        const val CANDIDATES = 120
    }
}

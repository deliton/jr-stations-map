package net.sakurabit.japanstationmap.feature.map

import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.StationDetail
import net.sakurabit.japanstationmap.core.data.StationStore
import net.sakurabit.japanstationmap.core.data.TownFact

data class MapSelection(
    val detail: StationDetail,
    val fact: TownFact?,
    val hasPlaces: Boolean = false,
)

class MapSelectionModel(
    private var store: StationStore?,
) {
    val places = MapPlacesModel(store)
    var selection by mutableStateOf<MapSelection?>(null)
        private set
    var selectedId by mutableStateOf<String?>(null)
        private set
    var isTapped = false
        private set
    var dismissals by mutableIntStateOf(0)
        private set
    var showsArea by mutableStateOf(false)
        private set
    private var loads = 0

    val marked: SelectedStation?
        get() = selection?.let { SelectedStation.of(it.detail) }

    fun attach(store: StationStore?) {
        places.attach(store)
        if (this.store == null) this.store = store
    }

    fun togglePlace(
        id: String,
        project: Projection,
    ) {
        places.toggle(id, project)
        closeArea()
    }

    fun toggleArea() {
        places.deselect()
        showsArea = !showsArea
    }

    fun closeArea() {
        if (!showsArea) return
        showsArea = false
        dismissals += 1
    }

    fun deselect() {
        loads += 1
        dismissals += 1
        selection = null
        selectedId = null
        isTapped = true
        showsArea = false
    }

    suspend fun select(id: String) {
        places.deselect()
        pick(id)
    }

    suspend fun pick(id: String) {
        isTapped = true
        load(id)
    }

    suspend fun arrive(id: String) {
        isTapped = false
        load(id)
    }

    suspend fun start(center: Coordinate) {
        val store = store
        if (selectedId != null || isTapped || store == null) return
        val nearest = reading { store.nearestStations(center, 1).firstOrNull() }
        if (nearest == null || selectedId != null || isTapped) return
        load(nearest.id)
    }

    private suspend fun load(id: String) {
        selectedId = id
        loads += 1
        val ticket = loads
        val found = store?.let { read(it, id) }
        if (ticket != loads) return
        if (found == null) {
            selectedId = selection?.detail?.id
            return
        }
        selection = found
        if (found.fact == null) showsArea = false
    }

    private suspend fun read(
        store: StationStore,
        id: String,
    ): MapSelection? {
        val detail = reading { store.station(id) } ?: return null
        val history = reading { store.history(id) }
        val nearby = reading { store.places(id) }
        return MapSelection(detail, TownFact.of(history?.town), nearby?.isNotEmpty() == true)
    }
}

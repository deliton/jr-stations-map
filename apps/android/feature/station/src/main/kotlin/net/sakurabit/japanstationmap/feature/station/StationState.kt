package net.sakurabit.japanstationmap.feature.station

import androidx.compose.foundation.ScrollState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.Immutable
import androidx.compose.runtime.Stable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.unit.Dp
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import net.sakurabit.japanstationmap.core.data.LineStop
import net.sakurabit.japanstationmap.core.data.Loadable
import net.sakurabit.japanstationmap.core.data.PlaceSummary
import net.sakurabit.japanstationmap.core.data.StationStore

@Immutable
data class StationActions(
    val onBack: () -> Unit,
    val onOpenStation: (String) -> Unit,
    val onOpenLine: (String) -> Unit,
    val onOpenPlace: (String) -> Unit,
) {
    companion object {
        val none = StationActions(onBack = {}, onOpenStation = {}, onOpenLine = {}, onOpenPlace = {})
    }
}

@Immutable
data class ExploreHeaderSlot(
    val content: StationContent,
    val topInset: Dp,
    val openMapWidth: Dp,
    val showsMap: Boolean,
)

@Immutable
class StationExplore(
    val header: @Composable (ExploreHeaderSlot) -> Unit,
    val section: @Composable (places: List<PlaceSummary>, onOpenPlace: (String) -> Unit) -> Unit,
) {
    companion object {
        val none = StationExplore(header = {}, section = { _, _ -> })
    }
}

@Stable
class StationPageState(
    lines: List<StationLineItem>,
    openLines: Set<String> = emptySet(),
    section: StationSection = StationSection.Overview,
) {
    var lines: List<StationLineItem> by mutableStateOf(lines)
        private set
    var openLines: Set<String> by mutableStateOf(openLines)
        private set
    var section: StationSection by mutableStateOf(section)
    val scroll = ScrollState(initial = 0)

    fun setOpen(id: String, isOpen: Boolean) {
        openLines = if (isOpen) openLines + id else openLines - id
    }

    fun setStretch(id: String, stretch: LineStretch) {
        lines = lines.map { if (it.id == id) it.copy(stretch = stretch) else it }
    }

    fun stretch(id: String): LineStretch = lines.first { it.id == id }.stretch

    fun departure(id: String, stop: LineStop): StationDeparture? {
        val place = lines.indexOfFirst { it.id == id }
        if (place < 0) return null
        return StationDeparture(stop = stop, line = lines[place], place = place, openLines = openLines)
    }

    fun returnInterrupted() {
        lines = lines.map { line ->
            val isHeld = line.stretch.isMoving || line.stretch.isLeaving
            if (isHeld) line.copy(stretch = line.stretch.returnHere()) else line
        }
    }
}

@Stable
class StationScreenState(
    private val id: String,
    private val store: StationStore?,
    private val scope: CoroutineScope,
    private val section: StationSection = StationSection.Overview,
) {
    var journey: Loadable<StationJourney> by mutableStateOf(Loadable.Loading)
        private set

    fun hasDarkHeader(topInset: Int): Boolean =
        journey.value?.pages.orEmpty().any { it.showsDarkHeader(topInset) }

    suspend fun load() {
        if (journey is Loadable.Loaded) return
        journey = Loadable.from { content(id)?.let { StationJourney(it, scope, section, ::content) } }
    }

    private suspend fun content(id: String): StationContent? =
        withContext(Dispatchers.Default) { StationContent.load(id, store) }
}

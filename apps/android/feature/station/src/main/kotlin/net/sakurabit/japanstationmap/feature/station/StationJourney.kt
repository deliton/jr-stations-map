package net.sakurabit.japanstationmap.feature.station

import androidx.compose.runtime.Stable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Deferred
import kotlinx.coroutines.async
import net.sakurabit.japanstationmap.core.data.LineStop

data class StationArrival(val lineId: String, val top: Double, val openLines: Set<String>)

data class StationDeparture(
    val stop: LineStop,
    val line: StationLineItem,
    val place: Int,
    val openLines: Set<String>,
)

@Stable
class JourneyPage(
    val id: Int,
    val content: StationContent,
    val arrival: StationArrival? = null,
    section: StationSection = StationSection.Overview,
) {
    val state = StationPageState(content.lines, arrival?.openLines.orEmpty(), section)
    val pin = PagePin()
    var headerHeight: Int by mutableIntStateOf(0)
    var hasArrived = false

    fun showsDarkHeader(topInset: Int): Boolean =
        state.section == StationSection.History && headerHeight - state.scroll.value > topInset / 2
}

@Stable
class StationJourney(
    content: StationContent,
    private val scope: CoroutineScope,
    section: StationSection = StationSection.Overview,
    private val load: suspend (String) -> StationContent?,
) {
    var pages: List<JourneyPage> by mutableStateOf(listOf(JourneyPage(id = 0, content = content, section = section)))
        private set

    private val loads = mutableMapOf<String, Deferred<StationContent?>>()

    val isChangingPage: Boolean get() = pages.size > 1

    fun isFront(page: JourneyPage): Boolean = page.id == pages.first().id

    fun prepare(stop: LineStop) {
        loading(stop)
    }

    suspend fun content(stop: LineStop): StationContent? {
        val content = loading(stop).await()
        loads.remove(stop.station.id)
        return content
    }

    fun enter(content: StationContent, departure: StationDeparture, top: Double) {
        val arrival = StationArrival(
            lineId = departure.line.id,
            top = top,
            openLines = departure.openLines + departure.line.id,
        )
        pages = pages + JourneyPage(id = pages.last().id + 1, content = content.arriving(departure), arrival = arrival)
    }

    fun show(page: JourneyPage) {
        pages = pages.filter { it.id >= page.id }
    }

    private fun loading(stop: LineStop): Deferred<StationContent?> =
        loads.getOrPut(stop.station.id) { scope.async { runCatchingLoad { load(stop.station.id) } } }
}

internal suspend fun <Value> runCatchingLoad(load: suspend () -> Value?): Value? =
    runCatching { load() }.onFailure { if (it is CancellationException) throw it }.getOrNull()

@Stable
class StationWalk(val journey: StationJourney, val page: JourneyPage) {
    val isFront: Boolean get() = journey.isFront(page)

    suspend fun leave(departure: StationDeparture): Boolean {
        val content = journey.content(departure.stop)
        val top = page.pin.tops[departure.line.id]
        if (content == null || top == null) return false
        journey.enter(content, departure, top)
        return true
    }

    suspend fun leaveOrOpen(departure: StationDeparture, onOpenStation: (String) -> Unit): Boolean {
        val left = leave(departure)
        if (!left) onOpenStation(departure.stop.station.id)
        return left
    }
}

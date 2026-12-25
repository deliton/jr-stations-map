package net.sakurabit.japanstationmap.feature.station

import androidx.compose.animation.core.Animatable
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.Immutable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.Stable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.zIndex
import kotlinx.coroutines.async
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.delay
import net.sakurabit.japanstationmap.core.design.JRIconButtonKind
import net.sakurabit.japanstationmap.core.design.LoadingView
import net.sakurabit.japanstationmap.core.design.ScreenChrome
import net.sakurabit.japanstationmap.core.design.StationSkeletonPage

@Immutable
data class StationSlots(
    val explore: StationExplore,
    val actions: StationActions,
    val topInset: Dp,
    val showsMap: Boolean = true,
)

@Composable
fun StationScreen(
    state: StationScreenState,
    explore: StationExplore,
    actions: StationActions,
    isAnimated: Boolean = true,
) {
    LaunchedEffect(state) { state.load() }
    val topInset = topInset()
    val topInsetPixels = with(LocalDensity.current) { topInset.roundToPx() }
    ScreenChrome(
        kind = JRIconButtonKind.Floating,
        isDark = state.hasDarkHeader(topInsetPixels),
        onBack = actions.onBack,
    ) {
        LoadingView(state.journey, isAnimated, placeholder = { StationSkeletonPage() }) { journey ->
            StationJourneyView(journey, StationSlots(explore, actions, topInset), isAnimated)
        }
    }
}

@Stable
class PageDissolve {
    var page: JourneyPage? by mutableStateOf(null)
        private set
    private val opacity = Animatable(1f)

    fun opacity(page: JourneyPage): Float = if (page === this.page) opacity.value else 1f

    suspend fun show(next: JourneyPage, journey: StationJourney) {
        opacity.snapTo(1f)
        page = journey.pages.first()
        journey.show(next)
        opacity.animateTo(0f, StationMotion.dissolve)
        page = null
    }
}

@Composable
fun StationJourneyView(journey: StationJourney, slots: StationSlots, isAnimated: Boolean) {
    val dissolve = remember(journey) { PageDissolve() }
    Box(Modifier.fillMaxSize()) {
        (listOfNotNull(dissolve.page) + journey.pages).forEach { page ->
            key(page.id) {
                val isFront = journey.isFront(page)
                Box(
                    Modifier
                        .zIndex(-page.id.toFloat())
                        .graphicsLayer { alpha = dissolve.opacity(page) }
                        .then(if (isFront) Modifier else Modifier.clearAndSetSemantics {}),
                ) {
                    StationOverview(StationWalk(journey, page), slots, isAnimated && page.arrival == null)
                }
                LaunchedEffect(page) { arrive(page) { dissolve.show(page, journey) } }
            }
        }
    }
}

private suspend fun arrive(page: JourneyPage, show: suspend () -> Unit) {
    val arrival = page.arrival ?: return
    if (page.hasArrived) return
    coroutineScope {
        val pause = async { delay(StationMotion.ARRIVAL_PAUSE_MILLIS) }
        page.pin.align(arrival.lineId, arrival.top)
        pause.await()
    }
    page.hasArrived = true
    show()
}

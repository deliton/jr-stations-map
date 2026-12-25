package net.sakurabit.japanstationmap.feature.station

import androidx.compose.animation.core.Animatable
import androidx.compose.foundation.background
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
import net.sakurabit.japanstationmap.core.design.JRColor
import net.sakurabit.japanstationmap.core.design.JRIconButtonKind
import net.sakurabit.japanstationmap.core.design.LoadingView
import net.sakurabit.japanstationmap.core.design.ScreenChrome
import net.sakurabit.japanstationmap.core.design.StationSkeletonPage
import net.sakurabit.japanstationmap.core.design.topInset

@Immutable
data class StationSlots(
    val explore: StationExplore,
    val actions: StationActions,
    val topInset: Dp,
    val showsMap: Boolean = true
)

@Composable
fun StationScreen(
    state: StationScreenState,
    explore: StationExplore,
    actions: StationActions,
    modifier: Modifier = Modifier,
    isAnimated: Boolean = true
) {
    LaunchedEffect(state) { state.load() }
    val topInset = topInset()
    val topInsetPixels = with(LocalDensity.current) { topInset.roundToPx() }
    ScreenChrome(
        onBack = actions.onBack,
        modifier = modifier.fillMaxSize().background(JRColor.BgPage.color),
        kind = JRIconButtonKind.floating,
        isDark = state.hasDarkHeader(topInsetPixels)
    ) {
        LoadingView(
            state = state.journey,
            placeholder = { StationSkeletonPage() },
            modifier = Modifier.fillMaxSize(),
            isAnimated = isAnimated
        ) { journey ->
            StationJourneyView(journey, StationSlots(explore, actions, topInset), isAnimated = isAnimated)
        }
    }
}

@Stable
class PageDissolve(private val journey: StationJourney) {
    var leaving: JourneyPage? by mutableStateOf(null)
        private set
    private val progress = Animatable(1f)

    fun opacity(page: JourneyPage): Float = if (leaving != null && journey.isFront(page)) progress.value else 1f

    fun depth(page: JourneyPage): Float = if (page === leaving) -Float.MAX_VALUE else -page.id.toFloat()

    suspend fun show(next: JourneyPage) {
        progress.snapTo(0f)
        leaving = journey.pages.first()
        journey.show(next)
        progress.animateTo(1f, StationMotion.dissolve)
        leaving = null
    }
}

@Composable
fun StationJourneyView(
    journey: StationJourney,
    slots: StationSlots,
    modifier: Modifier = Modifier,
    isAnimated: Boolean = true
) {
    val dissolve = remember(journey) { PageDissolve(journey) }
    Box(modifier.fillMaxSize()) {
        for (page in listOfNotNull(dissolve.leaving) + journey.pages) {
            key(page.id) {
                val isFront = journey.isFront(page)
                Box(
                    Modifier
                        .zIndex(dissolve.depth(page))
                        .graphicsLayer { alpha = dissolve.opacity(page) }
                        .then(if (isFront) Modifier else Modifier.clearAndSetSemantics {})
                ) {
                    StationOverview(StationWalk(journey, page), slots, isAnimated && page.arrival == null)
                }
                LaunchedEffect(page) { arrive(page) { dissolve.show(page) } }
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

package net.sakurabit.japanstationmap.feature.station

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.asPaddingValues
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.navigationBars
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.dp
import kotlin.math.roundToInt
import net.sakurabit.japanstationmap.core.design.CreditsFooter
import net.sakurabit.japanstationmap.core.design.JRColor
import net.sakurabit.japanstationmap.core.design.SegmentedControl
import net.sakurabit.japanstationmap.core.design.Space
import net.sakurabit.japanstationmap.core.design.StatGrid
import net.sakurabit.japanstationmap.core.design.rememberReveal
import net.sakurabit.japanstationmap.core.design.reveal

@Composable
internal fun topInset(): Dp = WindowInsets.safeDrawing.asPaddingValues().calculateTopPadding()

@Composable
private fun bottomInset(): Dp = WindowInsets.navigationBars.asPaddingValues().calculateBottomPadding()

@Composable
internal fun StationOverview(walk: StationWalk, slots: StationSlots, isAnimated: Boolean) {
    val page = walk.page
    val state = page.state
    val density = LocalDensity.current
    val measure = remember(page, density) { PageMeasure(page, density) }
    LaunchedEffect(page) { state.returnInterrupted() }
    Column(
        modifier = Modifier
            .fillMaxSize()
            .background(JRColor.BgPage.color)
            .testTag("station.${page.content.detail.id}")
            .onSizeChanged(measure::viewChanged)
            .verticalScroll(state.scroll, enabled = !(walk.isFront && walk.journey.isChangingPage))
            .onSizeChanged(measure::contentChanged)
            .padding(bottom = Space.pt40 + page.pin.filler.dp + bottomInset()),
        verticalArrangement = Arrangement.spacedBy(Space.pt16)
    ) {
        StationSectionHeader(page, slots, isAnimated)
        SegmentedControl(
            options = page.content.sections.map { it.segment },
            selection = state.section.segment.id,
            onSelect = { state.section = StationSection.of(it) },
            modifier = Modifier
                .testTag("station.sections")
                .padding(horizontal = Space.pt16)
                .reveal(rememberReveal(order = 2, isAnimated = isAnimated))
        )
        Box(Modifier.padding(horizontal = Space.pt16).reveal(rememberReveal(order = 3, isAnimated = isAnimated))) {
            StationSectionContent(walk, slots, isAnimated)
        }
        CreditsFooter(
            credits = page.content.credits(state.section),
            modifier = Modifier.padding(horizontal = Space.pt16).padding(top = Space.pt16)
        )
    }
}

private class PageMeasure(private val page: JourneyPage, private val density: Density) {
    init {
        page.pin.scrollTo = { page.state.scroll.scrollTo((it * density.density).roundToInt()) }
    }

    fun viewChanged(size: IntSize) {
        page.pin.heights = page.pin.heights.copy(view = points(size))
    }

    fun contentChanged(size: IntSize) {
        page.pin.heights = page.pin.heights.copy(content = points(size))
    }

    private fun points(size: IntSize): Double = size.height / density.density.toDouble()
}

@Composable
private fun StationSectionContent(walk: StationWalk, slots: StationSlots, isAnimated: Boolean) {
    val content = walk.page.content
    val state = walk.page.state
    when (state.section) {
        StationSection.History -> StationHistorySection(
            page = remember(content.history) { HistoryPage.of(content.history) },
            isAnimated = isAnimated,
            onNearby = { state.section = StationSection.Explore }.takeIf { content.hasPlaces }
        )

        StationSection.Explore -> slots.explore.section(content.places, slots.actions.onOpenPlace)

        StationSection.Overview -> StationOverviewSection(walk, slots.actions)
    }
}

@Composable
private fun StationOverviewSection(walk: StationWalk, actions: StationActions) {
    val content = walk.page.content
    val state = walk.page.state
    Column(verticalArrangement = Arrangement.spacedBy(Space.pt24)) {
        val stats = stationStats(content.detail, content.ownLineCount)
        if (stats.isNotEmpty()) {
            StatGrid(stats, Modifier.testTag("station.stats"))
        }
        if (state.lines.isNotEmpty()) {
            StationLinesSection(
                state = state,
                otherLines = StationFacts.otherLines(content.detail.otherLines),
                actions = rememberLineActions(walk, actions)
            )
        }
        StationAboutSection(content.detail.about, content.fact)
        StationLinks(content, onShow = { state.section = it })
    }
}

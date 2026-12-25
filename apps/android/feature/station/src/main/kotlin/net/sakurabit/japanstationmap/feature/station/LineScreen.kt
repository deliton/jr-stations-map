package net.sakurabit.japanstationmap.feature.station

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.asPaddingValues
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.navigationBars
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.foundation.lazy.LazyListState
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.Immutable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.Stable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import net.sakurabit.japanstationmap.core.data.LineLayout
import net.sakurabit.japanstationmap.core.data.LineProfile
import net.sakurabit.japanstationmap.core.data.LineStopGroup
import net.sakurabit.japanstationmap.core.data.Loadable
import net.sakurabit.japanstationmap.core.data.StationStore
import net.sakurabit.japanstationmap.core.design.CreditsFooter
import net.sakurabit.japanstationmap.core.design.JRColor
import net.sakurabit.japanstationmap.core.design.JRIconButtonKind
import net.sakurabit.japanstationmap.core.design.LoadingView
import net.sakurabit.japanstationmap.core.design.RevealState
import net.sakurabit.japanstationmap.core.design.ScreenChrome
import net.sakurabit.japanstationmap.core.design.ScreenCredits
import net.sakurabit.japanstationmap.core.design.SkeletonListCard
import net.sakurabit.japanstationmap.core.design.Space
import net.sakurabit.japanstationmap.core.design.rememberReveal
import net.sakurabit.japanstationmap.core.design.reveal
import net.sakurabit.japanstationmap.core.design.topInset

private const val SKELETON_ROWS = 6

@Stable
class LineScreenState(private val id: String, private val store: StationStore?) {
    var profile: Loadable<LineProfile> by mutableStateOf(Loadable.Loading)
        private set
    val list = LazyListState()

    suspend fun load() {
        if (profile is Loadable.Loaded) return
        profile = Loadable.from { store?.line(id) }
    }
}

@Composable
fun LineScreen(
    state: LineScreenState,
    actions: StationActions,
    modifier: Modifier = Modifier,
    isAnimated: Boolean = true
) {
    LaunchedEffect(state) { state.load() }
    ScreenChrome(
        onBack = actions.onBack,
        modifier = modifier.fillMaxSize().background(JRColor.BgPage.color),
        kind = JRIconButtonKind.square
    ) {
        LoadingView(
            state = state.profile,
            modifier = Modifier.fillMaxSize(),
            isAnimated = isAnimated,
            placeholder = {
                Box(Modifier.padding(Space.pt16).padding(top = Space.pt40 + topInset())) {
                    SkeletonListCard(rows = SKELETON_ROWS)
                }
            }
        ) { profile ->
            LineShell(profile, LinePageLook(topInset(), actions, isAnimated), state.list)
        }
    }
}

private class LineReveals(
    val header: RevealState,
    val trace: RevealState,
    val links: RevealState,
    val stops: RevealState
)

@Composable
private fun rememberLineReveals(isAnimated: Boolean) = LineReveals(
    header = rememberReveal(order = 1, isAnimated = isAnimated),
    trace = rememberReveal(order = 2, isAnimated = isAnimated),
    links = rememberReveal(order = 3, isAnimated = isAnimated),
    stops = rememberReveal(order = 4, isAnimated = isAnimated)
)

@Immutable
data class LinePageLook(val topInset: Dp, val actions: StationActions, val isAnimated: Boolean)

@Composable
internal fun LineShell(profile: LineProfile, look: LinePageLook, list: LazyListState = rememberLazyListState()) {
    val actions = look.actions
    val groups = remember(profile) { LineLayout.groups(profile) }
    val reveals = rememberLineReveals(look.isAnimated)
    val bottomInset = WindowInsets.navigationBars.asPaddingValues().calculateBottomPadding()
    LazyColumn(
        modifier = Modifier.fillMaxSize().background(JRColor.BgPage.color).testTag("line.${profile.line.id}"),
        state = list,
        contentPadding = PaddingValues(
            start = Space.pt16,
            top = 64.dp + look.topInset,
            end = Space.pt16,
            bottom = Space.pt40 + bottomInset
        )
    ) {
        item(key = "header") { LineHeader(profile, Modifier.reveal(reveals.header)) }
        profile.trace.area?.let { area ->
            item(key = "trace") {
                LineTraceView(profile, area, Modifier.padding(top = Space.pt16).reveal(reveals.trace))
            }
        }
        if (LineRelations.exist(profile)) {
            item(key = "relations") {
                LineRelationsCard(
                    LineRelations.of(profile),
                    onOpen = actions.onOpenLine,
                    modifier = Modifier.padding(top = Space.pt16).reveal(reveals.links)
                )
            }
        }
        val rail = LineRailLook(profile.line, hasTitles = groups.size > 1, onOpen = actions.onOpenStation)
        groups.forEach { stopGroup(it, rail, reveals.stops) }
        item(key = "credits") {
            CreditsFooter(ScreenCredits.of(lineShapes = profile.trace.usesShape), Modifier.padding(top = Space.pt16))
        }
    }
}

private fun LazyListScope.stopGroup(group: LineStopGroup, look: LineRailLook, reveal: RevealState) {
    if (look.hasTitles) {
        item(key = "title ${group.id}") {
            LineGroupTitle(group, Modifier.padding(top = Space.pt16, bottom = Space.pt8).reveal(reveal))
        }
    }
    itemsIndexed(group.stops, key = { _, stop -> "${group.id} ${stop.id}" }) { index, stop ->
        val position = LineStopPosition(index, group.stops.size)
        val gap = if (position.isFirst && !look.hasTitles) Space.pt16 else 0.dp
        LineStopRow(stop, position, look, Modifier.padding(top = gap).reveal(reveal))
    }
}

package net.sakurabit.japanstationmap.feature.places

import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.ContentTransform
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.foundation.background
import androidx.compose.foundation.gestures.awaitEachGesture
import androidx.compose.foundation.gestures.awaitFirstDown
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.input.pointer.PointerEventPass
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import net.sakurabit.japanstationmap.core.data.RecentSearchStore
import net.sakurabit.japanstationmap.core.data.SearchResults
import net.sakurabit.japanstationmap.core.data.StationStore
import net.sakurabit.japanstationmap.core.design.CreditsFooter
import net.sakurabit.japanstationmap.core.design.JRColor
import net.sakurabit.japanstationmap.core.design.Motion
import net.sakurabit.japanstationmap.core.design.RecentSearches
import net.sakurabit.japanstationmap.core.design.SearchEmptyState
import net.sakurabit.japanstationmap.core.design.SearchFieldActions
import net.sakurabit.japanstationmap.core.design.SearchFieldState
import net.sakurabit.japanstationmap.core.design.SearchHeader
import net.sakurabit.japanstationmap.core.design.SearchLoadingState
import net.sakurabit.japanstationmap.core.design.SearchResultsList
import net.sakurabit.japanstationmap.core.design.Space
import net.sakurabit.japanstationmap.core.design.StatusMessage
import net.sakurabit.japanstationmap.core.design.StatusTexts
import net.sakurabit.japanstationmap.core.location.UserFix

class SearchSources(val store: StationStore?, val recents: RecentSearchStore, val fix: () -> UserFix?)

class SearchExits(val onOpen: (path: String) -> Unit, val onClose: () -> Unit)

@Composable
fun SearchScreen(
    model: SearchModel,
    sources: SearchSources,
    exits: SearchExits,
    modifier: Modifier = Modifier,
    isAnimated: Boolean = true,
) {
    LaunchedEffect(model.trigger, sources.store) { model.run(sources.store) }
    LaunchedEffect(model) { if (isAnimated) model.isEditing = true }
    Column(
        modifier
            .fillMaxSize()
            .background(JRColor.Surface.color)
            .statusBarsPadding()
            .navigationBarsPadding()
            .imePadding(),
    ) {
        SearchHeader(
            state = SearchFieldState(model.text, model.isEditing),
            actions = SearchFieldActions(onText = { model.text = it }, onEditing = { model.isEditing = it }),
            onBack = exits.onClose,
        )
        SearchBody(model, sources, exits, isAnimated)
    }
}

@Composable
private fun SearchBody(model: SearchModel, sources: SearchSources, exits: SearchExits, isAnimated: Boolean) {
    AnimatedContent(
        targetState = model.state,
        modifier = Modifier
            .fillMaxSize()
            .draggingBelow { model.isEditing = false }
            .verticalScroll(model.scroll),
        transitionSpec = { ContentTransform(fadeIn(Motion.fade()), fadeOut(Motion.fade()), sizeTransform = null) },
        contentKey = ::kind,
        label = "search",
    ) { state ->
        when (state) {
            is SearchState.Idle -> RecentItems(sources.recents, model::pick)
            is SearchState.Searching -> SearchLoadingState(state.query, isAnimated = isAnimated)
            is SearchState.Found -> SearchFound(state.results, model, sources, exits)
            is SearchState.Failed -> StatusMessage(StatusTexts.failed(), onRetry = model::retry)
        }
    }
}

private fun kind(state: SearchState): String = when (state) {
    is SearchState.Idle -> "idle"
    is SearchState.Searching -> "searching"
    is SearchState.Found -> if (state.results.isEmpty) "empty" else "found"
    is SearchState.Failed -> "failed"
}

private fun Modifier.draggingBelow(action: () -> Unit): Modifier = pointerInput(Unit) {
    awaitEachGesture {
        awaitFirstDown(requireUnconsumed = false, pass = PointerEventPass.Initial)
        do {
            val event = awaitPointerEvent(PointerEventPass.Initial)
            if (event.changes.any { it.position.y > size.height }) action()
        } while (event.changes.any { it.pressed })
    }
}

@Composable
private fun RecentItems(recents: RecentSearchStore, onSelect: (String) -> Unit) {
    val items by recents.items.collectAsState()
    if (items.isEmpty()) return
    RecentSearches(items, onSelect, Modifier.testTag("search.recent"))
}

@Composable
private fun SearchFound(results: SearchResults, model: SearchModel, sources: SearchSources, exits: SearchExits) {
    if (results.isEmpty) {
        SearchEmptyState(results.query, Modifier.testTag("search.empty"))
        return
    }
    val credits = SearchMeta.credits(results)
    Column(Modifier.fillMaxWidth()) {
        SearchResultsList(
            query = results.query,
            groups = SearchFindings.groups(results, searchTitles(), sources.fix()),
            onSelect = {
                sources.recents.add(model.text)
                exits.onOpen(it.id)
            },
            modifier = Modifier.testTag("search.results"),
        )
        CreditsFooter(credits, Modifier.padding(start = Space.pt16, end = Space.pt16, bottom = Space.pt24))
    }
}

@Composable
internal fun searchTitles(): SearchTitles = SearchTitles(
    stations = stringResource(R.string.search_stations),
    lines = stringResource(R.string.search_lines),
    places = stringResource(R.string.search_places),
)

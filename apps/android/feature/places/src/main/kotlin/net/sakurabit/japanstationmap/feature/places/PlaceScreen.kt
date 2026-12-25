package net.sakurabit.japanstationmap.feature.places

import androidx.compose.foundation.ScrollState
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.navigationBars
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.Stable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalUriHandler
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import net.sakurabit.japanstationmap.core.data.Loadable
import net.sakurabit.japanstationmap.core.data.PlaceKind
import net.sakurabit.japanstationmap.core.data.StationStore
import net.sakurabit.japanstationmap.core.design.CreditsFooter
import net.sakurabit.japanstationmap.core.design.JRColor
import net.sakurabit.japanstationmap.core.design.LoadingView
import net.sakurabit.japanstationmap.core.design.ScreenChrome
import net.sakurabit.japanstationmap.core.design.Space
import net.sakurabit.japanstationmap.core.design.Stat
import net.sakurabit.japanstationmap.core.design.StatGrid
import net.sakurabit.japanstationmap.core.design.StationSkeletonPage
import net.sakurabit.japanstationmap.core.design.TitleBlock
import net.sakurabit.japanstationmap.core.design.TitleBlockStyle
import net.sakurabit.japanstationmap.core.design.TitleBlockText
import net.sakurabit.japanstationmap.core.design.icon
import net.sakurabit.japanstationmap.core.design.rememberReveal
import net.sakurabit.japanstationmap.core.design.reveal

@Stable
class PlaceScreenState(private val id: String, private val store: StationStore?) {
    var content: Loadable<PlaceContent> by mutableStateOf(Loadable.Loading)
        private set
    val scroll = ScrollState(initial = 0)

    suspend fun load() {
        if (content is Loadable.Loaded) return
        content = Loadable.from { PlaceContent.load(id, store) }
    }
}

@Composable
fun PlaceScreen(
    state: PlaceScreenState,
    onBack: () -> Unit,
    onOpenStation: (String) -> Unit,
    modifier: Modifier = Modifier,
    isAnimated: Boolean = true
) {
    LaunchedEffect(state) { state.load() }
    ScreenChrome(onBack, modifier.fillMaxSize().background(JRColor.BgPage.color)) {
        LoadingView(
            state = state.content,
            modifier = Modifier.fillMaxSize(),
            isAnimated = isAnimated,
            placeholder = { StationSkeletonPage() }
        ) { content ->
            PlaceOverview(content, onOpenStation, scroll = state.scroll, look = PlaceLook(isAnimated))
        }
    }
}

data class PlaceLook(val isAnimated: Boolean = true, val showsMap: Boolean = true)

@Composable
fun PlaceOverview(
    content: PlaceContent,
    onOpenStation: (String) -> Unit,
    modifier: Modifier = Modifier,
    scroll: ScrollState = rememberScrollState(),
    look: PlaceLook = PlaceLook()
) {
    val place = content.place
    val title = rememberReveal(order = 1, isAnimated = look.isAnimated)
    val details = rememberReveal(order = 2, isAnimated = look.isAnimated)
    Column(
        modifier = modifier
            .fillMaxSize()
            .background(JRColor.BgPage.color)
            .testTag("place.${place.id}")
            .verticalScroll(scroll)
            .windowInsetsPadding(WindowInsets.navigationBars)
            .padding(bottom = Space.pt40),
        verticalArrangement = Arrangement.spacedBy(Space.pt16)
    ) {
        PlacePhotoCarousel(place.photos, PlaceKind.of(place.category).category.icon)
        TitleBlock(
            text = TitleBlockText(PlaceFacts.eyebrow(place), place.name, PlaceFacts.subtitle(place)),
            modifier = Modifier.reveal(title),
            style = TitleBlockStyle.place
        )
        PlaceDetails(content, onOpenStation, look.showsMap, Modifier.padding(horizontal = Space.pt16).reveal(details))
    }
}

@Composable
private fun PlaceDetails(
    content: PlaceContent,
    onOpenStation: (String) -> Unit,
    showsMap: Boolean,
    modifier: Modifier = Modifier
) {
    val place = content.place
    val links = LocalUriHandler.current
    Column(modifier, verticalArrangement = Arrangement.spacedBy(Space.pt24)) {
        Column(verticalArrangement = Arrangement.spacedBy(Space.pt16)) {
            PlaceActions(
                website = place.website,
                onOpenMaps = { links.open(PlaceFacts.mapsUrl(place)) },
                onOpenWebsite = { place.website?.let(links::open) }
            )
            PlaceStats(content)
        }
        PlaceStory(place)
        PlaceGoodToKnow(content)
        PlaceStationsSection(content.stations, onOpenStation)
        if (showsMap) PlaceMapCard(place, content.stations)
        CreditsFooter(place.credits)
    }
}

@Composable
private fun PlaceStats(content: PlaceContent) {
    val stats = PlaceFacts.stats(content).map { Stat(it.id, stringResource(it.label), it.value) }
    if (stats.isNotEmpty()) StatGrid(stats, Modifier.testTag("place.stats"))
}

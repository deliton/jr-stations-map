package net.sakurabit.japanstationmap.feature.places

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.unit.dp
import androidx.test.ext.junit.runners.AndroidJUnit4
import net.sakurabit.japanstationmap.core.data.DatasetInfo
import net.sakurabit.japanstationmap.core.data.MemoryStorage
import net.sakurabit.japanstationmap.core.data.PlaceSummary
import net.sakurabit.japanstationmap.core.data.RecentSearchStore
import net.sakurabit.japanstationmap.core.data.StationSample
import net.sakurabit.japanstationmap.core.design.CreditsFooter
import net.sakurabit.japanstationmap.core.design.JRColor
import net.sakurabit.japanstationmap.core.design.JRIcons
import net.sakurabit.japanstationmap.core.design.JRTextScale
import net.sakurabit.japanstationmap.core.design.LocalLoadedPhotos
import net.sakurabit.japanstationmap.core.design.PlaceFilter
import net.sakurabit.japanstationmap.core.design.ScreenChrome
import net.sakurabit.japanstationmap.core.design.SearchResultsList
import net.sakurabit.japanstationmap.core.design.Space
import net.sakurabit.japanstationmap.core.location.UserFix
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.annotation.Config

private const val PHONE = "en-rUS-w375dp-h812dp-xxhdpi"
private const val TALL = "en-rUS-w375dp-h4000dp-xxhdpi"

@RunWith(AndroidJUnit4::class)
@Config(sdk = [36], qualifiers = PHONE)
class PlacesSnapshotTest : SnapshotTest() {
    private val drawn = listOf(DrawnPhoto.tall, DrawnPhoto.landscape, DrawnPhoto.wide)
        .associate { DrawnPhoto.url(it) to DrawnPhoto.drawing(it).asImageBitmap() }
    private val dataset =
        DatasetInfo(schemaVersion = 4, fetchedOn = "2026-12-21", stationCount = 4593, placeCount = 6016)

    @Test
    fun placeOverview() = page("Place-Overview") {
        PlaceOverview(PlaceSample.toji, onOpenStation = {}, isAnimated = false, showsMap = false)
    }

    @Test
    fun placeFewDetails() = page("Place-Few-details") {
        PlaceOverview(PlaceSample.bare, onOpenStation = {}, isAnimated = false, showsMap = false)
    }

    @Test
    fun placePhotoShapes() = page("Place-Photo-shapes") {
        CompositionLocalProvider(LocalLoadedPhotos provides drawn) {
            ScreenChrome(onBack = {}) {
                val content = PlaceSample.fivePhotosAndALongName
                PlaceOverview(content, onOpenStation = {}, isAnimated = false, showsMap = false)
            }
        }
    }

    @Test
    @Config(qualifiers = TALL)
    fun placeLastOfManyPhotos() = fitting("Place-Last-of-many-photos") {
        CompositionLocalProvider(LocalLoadedPhotos provides drawn) {
            Box(Modifier.background(JRColor.BgPage.color).padding(bottom = Space.pt16)) {
                PlacePhotoCarousel(PlaceSample.drawn(PlaceSample.mixed), JRIcons.Temple, selected = 7)
            }
        }
    }

    @Test
    @Config(qualifiers = TALL)
    fun placeSections() = pair("Place-Sections") {
        Column(verticalArrangement = Arrangement.spacedBy(Space.pt24)) {
            PlaceStory(PlaceSample.place)
            PlaceGoodToKnow(PlaceSample.toji)
            PlaceStationsSection(PlaceSample.toji.stations, onOpenStation = {})
            CreditsFooter(PlaceSample.place.credits)
        }
    }

    @Test
    fun exploreKyoto() = page("Explore-Kyoto") { Explore(ExploreSample.kyoto) }

    @Test
    fun exploreFood() = page("Explore-Food") { Explore(ExploreSample.kyoto, PlaceFilter.Food) }

    @Test
    fun exploreOutings() = page("Explore-Outings") { Explore(ExploreSample.outings) }

    @Test
    fun exploreByFerry() = page("Explore-By-ferry") { Explore(ExploreSample.byFerry) }

    @Test
    @Config(qualifiers = "ja-rJP-w375dp-h812dp-xxhdpi")
    fun exploreJapanese() = page("Explore-Japanese") { Explore(ExploreSample.kyoto, PlaceFilter.Temple) }

    @Test
    fun exploreOneCategoryAndEmpty() = page("Explore-One-category-and-empty") {
        Explore(ExploreSample.oneCategory, emptyList())
    }

    @Test
    @Config(qualifiers = TALL)
    fun exploreHeader() = pair("Explore-Header-without-the-map", inset = 0.dp) {
        val around = ExploreSurroundings(StationSample.kyoto, emptyList(), emptyList())
        ExploreHeader(around, ExploreHeaderFrame(topInset = 0.dp, showsMap = false))
    }

    @Test
    fun searchResults() = page("Search-Results") { Results(fix = null) }

    @Test
    fun searchResultsWithDistance() = page("Search-Results-with-distance") { Results(SearchSample.nearKyoto) }

    @Test
    fun searchRecent() = page("Search-Recent") {
        val recents = RecentSearchStore(MemoryStorage())
        for (text in listOf("Nara Line", "Arashiyama", "Fushimi Inari")) recents.add(text)
        val sources = SearchSources(store = null, recents = recents, fix = { null })
        SearchScreen(SearchModel(), sources, SearchExits(onOpen = {}, onClose = {}), isAnimated = false)
    }

    @Test
    fun credits() = page("Credits") { About() }

    @Test
    @Config(qualifiers = "ja-rJP-w375dp-h812dp-xxhdpi")
    fun creditsInJapanese() = page("Credits-Japanese") { About() }

    @Test
    fun onboarding() = page("Onboarding-Location-permission") {
        LocationPermissionScreen(onContinue = {}, isAnimated = false)
    }

    @Test
    fun onboardingInLargeText() = page("Large-text-Onboarding", JRTextScale.ACCESSIBILITY_3) {
        LocationPermissionScreen(onContinue = {}, isAnimated = false)
    }

    @Test
    @Config(qualifiers = TALL)
    fun splashMarkHalfway() = pair("Splash-Mark-halfway", ground = JRColor.MapBg) { SplashMark({ 0.5f }) }

    @Composable
    private fun About() {
        Box(Modifier.fillMaxSize().background(JRColor.BgPage.color)) { CreditsShell(dataset) }
    }

    @Composable
    private fun Explore(vararg places: List<PlaceSummary>) = Scrolling(JRColor.BgPage) {
        for (group in places) ExploreSection(group, onOpenPlace = {})
    }

    @Composable
    private fun Explore(places: List<PlaceSummary>, filter: PlaceFilter) = Scrolling(JRColor.BgPage) {
        ExploreSection(places, onOpenPlace = {}, startsWith = filter)
    }

    @Composable
    private fun Scrolling(ground: JRColor, content: @Composable () -> Unit) {
        Column(
            modifier = Modifier
                .fillMaxSize()
                .background(ground.color)
                .statusBarsPadding()
                .verticalScroll(rememberScrollState())
                .padding(Space.pt16),
            verticalArrangement = Arrangement.spacedBy(Space.pt24)
        ) { content() }
    }

    @Composable
    private fun Results(fix: UserFix?) {
        Column(Modifier.fillMaxSize().background(JRColor.Surface.color).statusBarsPadding().fillMaxWidth()) {
            SearchResultsList("Kyo", SearchFindings.groups(SearchSample.kyoto, searchTitles(), fix), onSelect = {})
        }
    }
}

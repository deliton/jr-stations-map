package net.sakurabit.japanstationmap.core.design

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.wrapContentWidth
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.DpSize
import androidx.compose.ui.unit.dp
import net.sakurabit.japanstationmap.core.data.LocalizedText
import net.sakurabit.japanstationmap.core.data.PlaceCategory

object DesignPreviews {
    private val nothing: () -> Unit = {}

    private fun pair(
        name: String,
        ground: PreviewGround = PreviewGround.Page,
        isInset: Boolean = true,
        content: @Composable () -> Unit
    ): JRPreview = JRPreview(name) {
        PreviewPair(ground = ground, inset = if (isInset) Space.pt16 else 0.dp, content = content)
    }

    private fun onMap(name: String, content: @Composable () -> Unit): JRPreview =
        pair(name, PreviewGround.Map, content = content)

    private fun edge(
        name: String,
        ground: PreviewGround = PreviewGround.Page,
        content: @Composable () -> Unit
    ): JRPreview = pair(name, ground, isInset = false, content = content)

    val all: List<JRPreview>
        get() =
            foundations + buttons + lists + places + search + markers + stationParts + loading + credits +
                JapanesePreviews.all

    private val foundations =
        listOf(
            pair("Foundations · Colors") { ColorTokensPreview() },
            pair("Foundations · Type") { TypeScalePreview() },
            pair("Foundations · Spacing") { MetricScalePreview(Space.scale) },
            pair("Foundations · Radius") { MetricScalePreview(Radius.scale, showsRadius = true) },
            pair("Foundations · Sizes") { MetricScalePreview(Size.scale) },
            pair("Icon · Set") { IconSetPreview() }
        )

    private val buttons =
        listOf(
            pair("Button · Primary and secondary") { SheetActionsPreview() },
            pair("Button · Primary with icon") { MapsButtonPreview() },
            pair("Button · States") { ButtonStatesPreview() },
            pair("Button · On dark", PreviewGround.Ink) { DarkButtonsPreview() },
            onMap("Button · Chip") { MapChipPreview() },
            onMap("IconButton · Over map") {
                Row(Modifier, Arrangement.spacedBy(Space.pt12), Alignment.CenterVertically) {
                    BackPreview(JRIconButtonKind.floating)
                    JRIconButton(JRIcons.Navigate, "", JRIconButtonKind.fab, nothing)
                }
            },
            pair("IconButton · On content") {
                Row(Modifier, Arrangement.spacedBy(Space.pt12), Alignment.CenterVertically) {
                    JRIconButton(JRIcons.Map, "", JRIconButtonKind.square, nothing)
                    BackPreview(JRIconButtonKind.plain)
                }
            },
            pair("IconButton · Dark header", PreviewGround.Ink) { BackPreview(JRIconButtonKind.dark) }
        )

    private val lists =
        listOf(
            pair("GlossaryCard · Single") { GlossaryCard(HistorySamples.glossary[0]) },
            pair("GlossaryCard · List") { GlossaryList(HistorySamples.glossary) },
            pair("KeyValueList · Facts") { KeyValueList(PlaceSamples.facts) },
            pair("ListGroup · Lines") { LinesPreview() },
            pair("ListGroup · Single row") { ListCard(listOf(LineSamples.list[0])) },
            pair("NavCard · History") { HistoryCardPreview() },
            pair("NavCard · Nearby") { NearbyCardPreview() },
            pair("TextCard · Card") { TextCard(listOf(PlaceSamples.unesco)) },
            pair("TextCard · Prose") { Prose(PlaceSamples.unesco) },
            pair("Timeline · Kyoto") {
                HistoryTimeline(HistorySamples.timeline, isAnimated = false, onNearby = nothing)
            },
            pair("Timeline · Latest event as the present") {
                HistoryTimeline(HistorySamples.latest, isAnimated = false, onNearby = nothing)
            }
        )

    private val places =
        listOf(
            pair("FilterGroup · All") { FilterGroup(PlaceFilter.All, {}) },
            pair("FilterGroup · Temple") { FilterGroup(PlaceFilter.Temple, {}) },
            pair("FilterGroup · Some categories") {
                val filters = listOf(PlaceFilter.All, PlaceFilter.Temple, PlaceFilter.Food)
                FilterGroup(PlaceFilter.Food, {}, filters = filters)
            },
            edge("PhotoGallery · Station") { GalleryPreview(PhotoHeroStyle.Station, current = 0) },
            edge("PhotoGallery · Place") { GalleryPreview(PhotoHeroStyle.Place, current = 2) },
            pair("PlaceCard · Grid") { PlaceGrid(PlaceSamples.nearKyoto, {}) },
            pair("PlaceCard · Single") { PlaceGrid(PlaceSamples.nearKyoto.take(1), {}) },
            onMap("PlaceCard · Outing tags") {
                Column(verticalArrangement = Arrangement.spacedBy(Space.pt8)) {
                    TagsPreview(PlaceCategory.outings.take(3))
                    TagsPreview(PlaceCategory.outings.takeLast(3))
                }
            },
            onMap("PlaceCard · Tags") {
                TagsPreview(
                    listOf(PlaceCategory.Temple, PlaceCategory.View, PlaceCategory.Food, PlaceCategory.Museum)
                )
            },
            pair("EmptyPhoto · Categories") { EmptyPhotosPreview() }
        )

    private val search =
        listOf(
            onMap("SearchBar · Idle") { SearchBar(nothing) },
            edge("SearchHeader · Typing", PreviewGround.Surface) { SearchHeaderPreview("Kyo", isEditing = true) },
            edge("SearchHeader · Focused empty", PreviewGround.Surface) {
                SearchHeaderPreview("", isEditing = true)
            },
            edge("SearchHeader · Idle", PreviewGround.Surface) { SearchHeaderPreview("", isEditing = false) },
            edge("SearchResultRow · Results") { SearchResultsList("Kyo", SearchSamples.kyoto(), {}) },
            edge("SearchResultRow · Recent") {
                RecentSearches(listOf("Fushimi Inari", "Arashiyama", "Nara Line"), {})
            },
            edge("SearchStates · Loading") { SearchLoadingState("Kyo", isAnimated = false) },
            edge("SearchStates · No results") { SearchEmptyState("Kyx") }
        )

    private val markers =
        listOf(
            onMap("LayerChip · On") { LayerChipsPreview(MapLayer.entries) },
            onMap("LayerChip · Off") { LayerChipsPreview(emptyList()) },
            onMap("MapCallout · Above pin") { TojiCalloutPreview() },
            onMap("MapCallout · Below pin") {
                val content = MapCalloutContent(PlaceSamples.kyotoTower, PlaceCategory.View, walkMinutes = 1)
                MapCallout(content, CalloutPlacement.BelowPin, nothing)
            },
            onMap("MapPin · Large") { PinsPreview(MapPinSize.large) },
            onMap("MapPin · Small") { PinsPreview(MapPinSize.small) },
            onMap("StationMarker · Stations") { StationDotsPreview() },
            onMap("StationMarker · Interchange") { HubPreview() },
            onMap("Shinkansen · Tag and badge") { ShinkansenMarksPreview() },
            onMap("Shinkansen · Stops") { ShinkansenStopsPreview() },
            onMap("UserLocation · Heading") { UserLocationMarker(heading = 45f, isAnimated = false) },
            onMap("UserLocation · No heading") { UserLocationMarker(isAnimated = false) }
        )

    private val stationParts =
        listOf(
            edge("BottomSheet · Nearest station", PreviewGround.Map) { NearestSheetPreview() },
            pair("LineBadge · Badges") { LineBadgeGroup(LineSamples.kyotoStation) },
            pair("LineBadge · Bar and chip") { BarsPreview() },
            pair("SegmentedControl · Station sections") { SectionsPreview("overview") },
            pair("SegmentedControl · Middle selected") { SectionsPreview("history") },
            pair("StatTile · Grid") { StatGrid(StatSamples.kyoto()) },
            pair("StatTile · Single") { StatTile(StatSamples.opened()) },
            edge("TitleBlock · Station") { TitleBlock(TitleSamples.station) },
            edge("TitleBlock · Place") { TitleBlock(TitleSamples.place, style = TitleBlockStyle.place) },
            JRPreview("Large text · Components") { LargeTextFrame { LargeComponentsPreview() } }
        )

    private val loading =
        listOf(
            edge("Skeleton · Search results") { Shimmering(isAnimated = false) { SkeletonResults() } },
            pair("Skeleton · Stat tiles") { Shimmering(isAnimated = false) { SkeletonStatGrid() } },
            pair("Skeleton · List group") { Shimmering(isAnimated = false) { SkeletonListCard() } },
            edge("Skeleton · Shimmer frame") {
                CompositionLocalProvider(LocalLoopProgress provides { 0.5f }) { SkeletonResults() }
            },
            pair("Status · Failed") { StatusMessage(StatusTexts.failed(), onRetry = nothing) },
            pair("Status · Missing") { StatusMessage(StatusTexts.missing()) }
        )

    private val credits =
        listOf(
            pair("Credits · Collapsed") { CreditsFooter(CreditSamples.all) },
            pair("Credits · Open") { CreditsFooter(CreditSamples.all, startsOpen = true) },
            pair("Credits · Open, Japanese") { Japanese { CreditsFooter(CreditSamples.all, startsOpen = true) } },
            pair("Credits · Each screen, open") {
                Column(verticalArrangement = Arrangement.spacedBy(Space.pt16)) {
                    for (credits in CreditSamples.screens) CreditsFooter(credits, startsOpen = true)
                }
            }
        )
}

object JapanesePreviews {
    val all =
        listOf(
            japanese("Japanese · Station") { JapaneseStationPreview() },
            japanese("Japanese · Nearest station", PreviewGround.Map, isInset = false) { NearestSheetPreview() },
            japanese("Japanese · Map", PreviewGround.Map) { JapaneseMapPreview() },
            japanese("Japanese · Place") { JapanesePlacePreview() },
            japanese("Japanese · Photos", isInset = false) { GalleryPreview(PhotoHeroStyle.Station, current = 1) },
            japanese("Japanese · Timeline") {
                HistoryTimeline(HistorySamples.timeline, isAnimated = false, onNearby = {})
            },
            japanese("Japanese · Glossary") { GlossaryList(HistorySamples.glossary) },
            japanese("Japanese · Search", isInset = false) { JapaneseSearchPreview() },
            japanese("Japanese · Buttons on dark", PreviewGround.Ink) { DarkButtonsPreview() }
        )

    private fun japanese(
        name: String,
        ground: PreviewGround = PreviewGround.Page,
        isInset: Boolean = true,
        content: @Composable () -> Unit
    ): JRPreview = JRPreview(name) {
        Japanese { PreviewPair(ground = ground, inset = if (isInset) Space.pt16 else 0.dp, content = content) }
    }

    @Composable
    private fun JapaneseStationPreview() {
        Column(verticalArrangement = Arrangement.spacedBy(Space.pt16)) {
            TitleBlock(TitleSamples.station)
            StatGrid(StatSamples.kyoto())
            SectionsPreview("overview")
            LinesPreview()
            HistoryCardPreview()
            NearbyCardPreview()
            SheetActionsPreview()
        }
    }

    @Composable
    private fun JapaneseMapPreview() {
        Column(verticalArrangement = Arrangement.spacedBy(Space.pt16)) {
            SearchBar({})
            LayerChipsPreview(listOf(MapLayer.Stations, MapLayer.History))
            TojiCalloutPreview()
            PinsPreview(MapPinSize.large)
            HubPreview()
            StationDotLabel(LineSamples.kyoto, LocalizedText("東福寺", "Tōfukuji"))
            MapChipPreview()
        }
    }

    @Composable
    private fun JapanesePlacePreview() {
        Column(verticalArrangement = Arrangement.spacedBy(Space.pt16)) {
            TitleBlock(TitleSamples.place, style = TitleBlockStyle.place)
            FilterGroup(PlaceFilter.Temple, {})
            PlaceGrid(PlaceSamples.nearKyoto, {})
            KeyValueList(PlaceSamples.facts)
            TextCard(listOf(PlaceSamples.unesco))
            MapsButtonPreview()
        }
    }

    @Composable
    private fun JapaneseSearchPreview() {
        Column {
            SearchHeaderPreview("京", isEditing = true)
            SearchResultsList("京", SearchSamples.kyoto(), {})
            RecentSearches(listOf("伏見稲荷", "嵐山", "奈良線"), {})
            SearchLoadingState("京", isAnimated = false)
            SearchEmptyState("京x")
        }
    }
}

@Composable
private fun BackPreview(kind: JRIconButtonKind) {
    JRIconButton(JRIcons.Back, stringResource(R.string.design_back), kind, {})
}

@Composable
private fun SheetActionsPreview() {
    Row(horizontalArrangement = Arrangement.spacedBy(Space.pt10)) {
        JRButton(stringResource(R.string.design_open_station), {}, Modifier.weight(1f))
        JRButton(stringResource(R.string.design_whats_nearby), {}, Modifier.weight(1f), JRButtonKind.secondary)
    }
}

@Composable
private fun MapsButtonPreview() {
    JRButton(
        title = stringResource(R.string.design_open_in_google_maps),
        onClick = {},
        kind = JRButtonKind.primaryLarge,
        icon = JRIcons.Pin
    )
}

@Composable
private fun MapChipPreview() {
    JRButton(stringResource(R.string.design_open_map), {}, kind = JRButtonKind.chip, icon = JRIcons.Map)
}

@Composable
private fun ButtonStatesPreview() {
    val title = stringResource(R.string.design_open_station)
    Column(verticalArrangement = Arrangement.spacedBy(Space.pt10)) {
        JRButton(title, {})
        JRButtonChrome(JRButtonKind.primary, isPressed = true) { JRButtonLabel(title, null, JRButtonKind.primary) }
        CompositionLocalProvider(LocalIsEnabled provides false) { JRButton(title, {}) }
    }
}

@Composable
private fun DarkButtonsPreview() {
    Column(
        verticalArrangement = Arrangement.spacedBy(Space.pt10),
        horizontalAlignment = Alignment.CenterHorizontally
    ) {
        JRButton(
            title = stringResource(R.string.design_use_my_location),
            onClick = {},
            kind = JRButtonKind.ctaLight,
            icon = JRIcons.Navigate
        )
        JRButton(stringResource(R.string.design_browse_the_map), {}, kind = JRButtonKind.ctaOutline)
        JRButton(
            title = stringResource(R.string.design_see_whats_nearby),
            onClick = {},
            kind = JRButtonKind.small,
            icon = JRIcons.Map
        )
    }
}

@Composable
private fun LinesPreview() {
    ListGroup(stringResource(R.string.design_lines_from_here), LineSamples.list, note = LineSamples.note)
}

@Composable
private fun HistoryCardPreview() {
    val text =
        NavCardText(
            title = stringResource(R.string.design_area_history),
            subtitle = stringResource(R.string.design_area_history_subtitle),
            icon = JRIcons.ClockHistory
        )
    NavCard(text, NavCardStyle.dark, {})
}

@Composable
private fun NearbyCardPreview() {
    val text =
        NavCardText(
            title = stringResource(R.string.design_nearby_sights),
            subtitle = stringResource(R.string.design_nearby_sights_subtitle),
            icon = JRIcons.Walker
        )
    NavCard(text, NavCardStyle.light, {})
}

@Composable
private fun GalleryPreview(style: PhotoHeroStyle, current: Int) {
    PhotoGallery(style, GalleryPhotos(PlaceSamples.thumbs, current), {}, {})
}

@Composable
private fun TagsPreview(categories: List<PlaceCategory>) {
    Row(horizontalArrangement = Arrangement.spacedBy(Space.pt8)) {
        for (category in categories) CategoryTag(category)
    }
}

@Composable
private fun EmptyPhotosPreview() {
    val gap = Arrangement.spacedBy(Space.pt8)
    Column(Modifier.fillMaxWidth().wrapContentWidth().width(286.dp), gap) {
        for (row in PlaceCategory.entries.chunked(3)) {
            Row(horizontalArrangement = gap) {
                for (category in row) {
                    val shape = ContinuousShape(Radius.pt12)
                    EmptyPhoto(category.icon, Size.hub, Modifier.size(90.dp).clip(shape))
                }
            }
        }
    }
}

@Composable
private fun SearchHeaderPreview(text: String, isEditing: Boolean) {
    SearchHeader(SearchFieldState(text, isEditing), SearchFieldActions({}, {}), {})
}

@Composable
private fun LayerChipsPreview(enabled: List<MapLayer>) {
    Row(horizontalArrangement = Arrangement.spacedBy(Space.pt8)) {
        for (layer in MapLayer.entries) LayerChip(layer, layer in enabled, {})
    }
}

@Composable
private fun TojiCalloutPreview() {
    val content = MapCalloutContent(PlaceSamples.toji, PlaceCategory.Temple, walkMinutes = 15)
    MapCallout(content, CalloutPlacement.AbovePin, {})
}

@Composable
private fun PinsPreview(size: MapPinSize) {
    Row(horizontalArrangement = Arrangement.spacedBy(Space.pt14)) {
        for (place in PlaceSamples.aroundKyoto) MapPin(place, size)
    }
}

@Composable
private fun StationDotsPreview() {
    Row(
        horizontalArrangement = Arrangement.spacedBy(Space.pt28),
        verticalAlignment = Alignment.CenterVertically
    ) {
        StationDotLabel(LineSamples.kyoto, LocalizedText("東福寺", "Tōfukuji"))
        Row(horizontalArrangement = Arrangement.spacedBy(Space.pt10)) {
            for (line in LineSamples.kyotoStation.subList(1, 4)) StationDot(line.color)
            StationDot(StationDotFrame.interchange.color)
        }
    }
}

@Composable
private fun HubPreview() {
    Row(
        horizontalArrangement = Arrangement.spacedBy(Space.pt10),
        verticalAlignment = Alignment.CenterVertically
    ) {
        InterchangeHub(LineSamples.kyotoStation.take(4))
        StationHubLabel(LocalizedText("京都", "Kyoto"))
    }
}

@Composable
private fun ShinkansenMarksPreview() {
    val row = Arrangement.spacedBy(Space.pt20)
    val size = DpSize(138.dp, 48.dp)
    val casing = JRColor.LineCasing.color
    val white = JRColor.OnColored.color
    Column(verticalArrangement = Arrangement.spacedBy(Space.pt16)) {
        Row(horizontalArrangement = row, verticalAlignment = Alignment.CenterVertically) {
            ShinkansenTag()
            LineBadge(LineSamples.shinkansen)
        }
        Row(horizontalArrangement = row) {
            val bright = Modifier.background(JRColor.ShinkansenBright.color).padding(Space.pt6)
            ShinkansenTrain(casing, white, size, bright)
            ShinkansenTrain(white, JRColor.ShinkansenNavy.color, size, Modifier.background(casing).padding(Space.pt6))
        }
    }
}

@Composable
private fun ShinkansenStopsPreview() {
    Row(
        modifier = Modifier.padding(Space.pt40),
        horizontalArrangement = Arrangement.spacedBy(80.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        ShinkansenStop(ShinkansenStopLook(Size.stationDot / 2, tag = null)) {
            StationDot(JRColor.ShinkansenBeam.color)
        }
        ShinkansenStop(ShinkansenStopLook(Size.stationDot / 2)) { StationDot(StationDotFrame.interchange.color) }
        ShinkansenStop(ShinkansenStopLook(Size.hub / 2)) { InterchangeHub(LineSamples.kyotoStation) }
    }
}

@Composable
private fun NearestSheetPreview() {
    NearestStationSheet(LineSamples.nearestStation, {}, {}, Modifier.padding(top = Space.pt40))
}

@Composable
private fun BarsPreview() {
    Row(
        horizontalArrangement = Arrangement.spacedBy(Space.pt10),
        verticalAlignment = Alignment.CenterVertically
    ) {
        LineBar(LineSamples.kyoto)
        LineBar(LineSamples.nara)
        LineChip(LineSamples.sagano)
        LineChip(LineSamples.biwako)
    }
}

@Composable
private fun SectionsPreview(selection: String) {
    SegmentedControl(Segment.stationSections, selection, {})
}

@Composable
private fun LargeComponentsPreview() {
    Column(verticalArrangement = Arrangement.spacedBy(Space.pt16)) {
        StatGrid(StatSamples.kyoto())
        SectionsPreview("overview")
        LineBadgeGroup(LineSamples.kyotoStation)
        KeyValueList(PlaceSamples.facts)
        JRButton(stringResource(R.string.design_open_station), {}, icon = JRIcons.ArrowRight)
        SearchBar({})
    }
}

package net.sakurabit.japanstationmap.core.design

import androidx.activity.ComponentActivity
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.test.SemanticsMatcher
import androidx.compose.ui.test.assert
import androidx.compose.ui.test.assertCountEquals
import androidx.compose.ui.test.assertHeightIsEqualTo
import androidx.compose.ui.test.assertIsNotEnabled
import androidx.compose.ui.test.assertIsOff
import androidx.compose.ui.test.assertIsOn
import androidx.compose.ui.test.assertIsSelected
import androidx.compose.ui.test.assertWidthIsEqualTo
import androidx.compose.ui.test.getUnclippedBoundsInRoot
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.isHeading
import androidx.compose.ui.test.junit4.v2.createAndroidComposeRule
import androidx.compose.ui.test.onAllNodesWithTag
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performSemanticsAction
import androidx.compose.ui.test.performTextInput
import androidx.compose.ui.text.TextLayoutResult
import androidx.compose.ui.unit.dp
import androidx.test.ext.junit.runners.AndroidJUnit4
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode

@RunWith(AndroidJUnit4::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
@Config(sdk = [36], qualifiers = "en-rUS-w375dp-h812dp-480dpi")
class ComponentTest {
    @get:Rule
    val rule = createAndroidComposeRule<ComponentActivity>()

    @Test
    fun aLayerChipTurnsItsLayerOnAndOff() {
        var isOn by mutableStateOf(false)
        rule.setContent { LayerChip(MapLayer.History, isOn, { isOn = it }) }
        rule.onNodeWithText("History").assertIsOff().performClick()
        rule.onNodeWithText("History").assertIsOn()
        assertTrue(isOn)
    }

    @Test
    fun theSectionBarSelectsItsSectionsLikeTabs() {
        var selection by mutableStateOf(Segment.overview.id)
        rule.setContent { SegmentedControl(Segment.stationSections, selection, { selection = it }) }
        rule.onNodeWithTag("segment.overview").assertIsSelected()
        rule
            .onNodeWithTag("segment.history")
            .assert(SemanticsMatcher.expectValue(SemanticsProperties.Role, Role.Tab))
            .performClick()
        rule.onNodeWithTag("segment.history").assertIsSelected()
        assertEquals("history", selection)
    }

    @Test
    fun aFilterReportsWhatWasPicked() {
        var selection by mutableStateOf(PlaceFilter.All)
        rule.setContent { FilterGroup(selection, { selection = it }) }
        rule.onNodeWithTag("filter.museum").performClick()
        rule.onNodeWithTag("filter.museum").assertIsSelected()
        assertEquals(PlaceFilter.Museum, selection)
    }

    @Test
    fun rowsAndCardsReportWhatWasPicked() {
        val picked = mutableListOf<String>()
        val place = PlaceSamples.nearKyoto[1]
        rule.setContent {
            Column {
                ListRow(LineSamples.list[1], showsDivider = false, onSelect = { picked += it.id })
                SearchResultRow(SearchSamples.kyoto()[1].results[0], "Kyo", { picked += it.id })
                RecentSearchRow("Arashiyama", { picked += it })
                PlaceCard(place, { picked += it.id }, Modifier.width(120.dp))
            }
        }
        for (text in listOf("Sagano Line", "Kyoto Line", "Arashiyama")) rule.onNodeWithText(text).performClick()
        rule.onNodeWithTag("placeCard.${place.id}").performClick()
        assertEquals(listOf("嵯峨野線", "JR京都線", "Arashiyama", place.id), picked)
    }

    @Test
    fun aThumbnailSelectsItsPhoto() {
        var current by mutableIntStateOf(0)
        rule.setContent {
            PhotoGallery(PhotoHeroStyle.Station, GalleryPhotos(PlaceSamples.thumbs, current), { current = it }, {})
        }
        rule.onNodeWithText("Platforms").performClick()
        assertEquals(2, current)
        rule.onNodeWithContentDescription("Photo 3 of 4").assertExists()
        rule.onNodeWithContentDescription("Page 3 of 4").assertExists()
    }

    @Test
    fun theSearchFieldReportsTypingAndClears() {
        var state by mutableStateOf(SearchFieldState("Kyo", isEditing = false))
        rule.setContent {
            SearchField(
                state = state,
                actions = SearchFieldActions({ state = state.copy(text = it) }, { state = state.copy(isEditing = it) })
            )
        }
        rule.onNodeWithContentDescription("Clear search").performClick()
        rule.waitForIdle()
        assertEquals("", state.text)
        rule.onNodeWithTag("search.field").performClick()
        rule.onNodeWithTag("search.field").performTextInput("Nara")
        rule.waitForIdle()
        assertEquals(SearchFieldState("Nara", isEditing = true), state)
    }

    @Test
    fun aDisabledButtonDoesNothing() {
        var presses = 0
        rule.setContent {
            CompositionLocalProvider(LocalIsEnabled provides false) { JRButton("Open", { presses += 1 }) }
        }
        rule.onNodeWithText("Open").performClick()
        assertEquals(0, presses)
        rule.onNode(hasText("Open")).assertIsNotEnabled()
    }

    @Test
    fun aMapPinSaysItsName() {
        rule.setContent { MapPin(PlaceSamples.toji, MapPinSize.large) }
        rule.onNodeWithContentDescription("Tō-ji").assertExists()
    }

    @Test
    fun aHubNamesItsLines() {
        rule.setContent { InterchangeHub(listOf(LineSamples.kyoto, LineSamples.nara)) }
        rule.onNodeWithContentDescription("Interchange: Kyoto Line and Nara Line").assertExists()
    }

    @Test
    fun aHeadingIsReadWithItsWholeText() {
        rule.setContent { SectionTitle("Saga-Arashiyama") }
        rule.onNodeWithText("Saga-Arashiyama").assert(isHeading())
    }

    @Test
    fun chipsWrapOnlyWhenTheyDoNotFit() {
        rule.setContent {
            Column {
                Box(Modifier.testTag("wide")) { Chips() }
                Box(Modifier.width(60.dp)) { Box(Modifier.testTag("narrow")) { Chips() } }
                Box(Modifier.testTag("empty")) { FlowLayout(8.dp) {} }
            }
        }
        rule.onNodeWithTag("wide").assertWidthIsEqualTo(88.dp).assertHeightIsEqualTo(10.dp)
        rule.onNodeWithTag("narrow").assertWidthIsEqualTo(40.dp).assertHeightIsEqualTo(28.dp)
        rule.onNodeWithTag("empty").assertWidthIsEqualTo(0.dp).assertHeightIsEqualTo(0.dp)
    }

    @Composable
    private fun Chips() {
        FlowLayout(8.dp) { repeat(2) { Box(Modifier.size(40.dp, 10.dp).background(Color.Red)) } }
    }

    @Test
    fun aNameLongerThanTheRowWrapsInsteadOfWideningThePage() {
        rule.setContent {
            Box(Modifier.width(200.dp)) {
                FlowLayout(8.dp, Modifier.testTag("name")) {
                    JRText("Higashi-Komoro Station", JRTextStyle.TitleStation, Color.Black)
                    JRText("東小諸駅", JRTextStyle.JpTitle, Color.Black)
                }
            }
        }
        val bounds = rule.onNodeWithTag("name").getUnclippedBoundsInRoot()
        assertTrue(bounds.right - bounds.left <= 200.dp)
        assertTrue(bounds.bottom - bounds.top > 100.dp)
    }

    @Test
    fun creditsStartClosedAndOpenOnATap() {
        rule.setContent {
            Column(Modifier.fillMaxWidth()) {
                CreditsFooter(CreditSamples.all)
                CreditsFooter(ScreenCredits.of())
            }
        }
        rule.onAllNodesWithTag("screenCredits").assertCountEquals(1)
        rule.onNodeWithTag("screenCredits.list").assertDoesNotExist()
        rule.onNodeWithTag("screenCredits.toggle").performClick()
        rule.waitForIdle()
        rule.onNodeWithTag("screenCredits.list").assertExists()
        rule.onAllNodesWithTag("credit.text").assertCountEquals(2)
        rule.onNodeWithTag("credit.openStreetMap").assert(hasText("Place data: © OpenStreetMap contributors (ODbL)"))
        rule.onNodeWithTag("screenCredits.toggle").performClick()
        rule.waitForIdle()
        rule.onNodeWithTag("screenCredits.list").assertDoesNotExist()
    }

    @Test
    fun theCatalogFindsAComponentByItsName() {
        rule.setContent { ComponentCatalog() }
        rule.onNodeWithTag("search.field").performClick()
        rule.onNodeWithTag("search.field").performTextInput("layerchip")
        rule.waitForIdle()
        rule.onNodeWithTag("playbook.LayerChip · On").assertExists()
        rule.onNodeWithTag("playbook.Foundations · Colors").assertDoesNotExist()
    }

    @Test
    fun theCatalogLeavesJapanesePreviewsToAJapanesePhone() {
        val japanese = DesignPreviews.all.filter { it.isJapanese }
        rule.setContent { ComponentCatalog(previews = japanese.take(1)) }
        rule.onNodeWithTag("playbook.${japanese[0].name}").assertDoesNotExist()
    }

    @Test
    fun aWebAddressStartsItsNewLinesAfterASlash() {
        val address = "https://www.openstreetmap.org/copyright"
        rule.setContent {
            JRText(address, JRTextStyle.Caption, Color.Black, Modifier.width(190.dp).testTag("address"))
        }
        val layouts = mutableListOf<TextLayoutResult>()
        rule.onNodeWithTag("address").performSemanticsAction(SemanticsActions.GetTextLayoutResult) { read ->
            assertTrue(read(layouts))
        }
        val layout = layouts.single()
        val lines = (0 until layout.lineCount).map { line ->
            layout.layoutInput.text.text.substring(layout.getLineStart(line), layout.getLineEnd(line)).trim('\u200B')
        }
        assertEquals(listOf("https://", "www.openstreetmap.org/", "copyright"), lines)
        rule.onNodeWithText(address).assertExists()
    }
}

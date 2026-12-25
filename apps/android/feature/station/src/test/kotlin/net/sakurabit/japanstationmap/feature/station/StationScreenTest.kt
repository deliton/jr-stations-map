package net.sakurabit.japanstationmap.feature.station

import android.content.Intent
import androidx.activity.ComponentActivity
import androidx.compose.foundation.text.BasicText
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.ui.test.SemanticsNodeInteraction
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.assertIsNotEnabled
import androidx.compose.ui.test.assertIsSelected
import androidx.compose.ui.test.assertTextEquals
import androidx.compose.ui.test.junit4.v2.createAndroidComposeRule
import androidx.compose.ui.test.onAllNodesWithTag
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import net.sakurabit.japanstationmap.core.data.FailingStore
import net.sakurabit.japanstationmap.core.data.HistorySample
import net.sakurabit.japanstationmap.core.data.StationSample
import net.sakurabit.japanstationmap.core.data.StationStore
import org.junit.Assert.assertEquals
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [36], qualifiers = "w375dp-h812dp-xxhdpi")
class StationScreenTest {
    @get:Rule
    val compose = createAndroidComposeRule<ComponentActivity>()

    private val opened = mutableListOf<String>()
    private val actions =
        StationActions(
            onBack = { opened.add("back") },
            onOpenStation = { opened.add("station $it") },
            onOpenLine = { opened.add("line $it") },
            onOpenPlace = { opened.add("place $it") }
        )
    private val explore =
        StationExplore(
            header = { BasicText("Explore header") },
            section = { places, _ -> BasicText("${places.size} places") }
        )

    private fun show(store: StationStore?): () -> StationScreenState {
        lateinit var state: StationScreenState
        compose.setContent {
            val scope = rememberCoroutineScope()
            state = remember { StationScreenState("Q801046", store, scope) }
            StationScreen(state, explore, actions, isAnimated = false)
        }
        return { state }
    }

    private fun showOverview(content: StationContent) {
        compose.setContent {
            val scope = rememberCoroutineScope()
            val journey = remember { StationJourney(content, scope) { null } }
            StationJourneyView(journey, StationSlots(explore, actions, Snapshots.topInset), isAnimated = false)
        }
    }

    private fun waitFor(tag: String): SemanticsNodeInteraction {
        compose.waitUntil(timeoutMillis = 5_000) {
            compose.onAllNodesWithTag(tag).fetchSemanticsNodes().isNotEmpty()
        }
        return compose.onNodeWithTag(tag)
    }

    @Test
    fun aStationLoadsAndBackLeavesIt() {
        show(FakeStationStore())
        waitFor("station.Q801046").assertIsDisplayed()
        compose.onNodeWithTag("screen.back").performClick()
        assertEquals(listOf("back"), opened)
    }

    @Test
    fun anUnknownStationSaysSoAndBackStillWorks() {
        show(FakeStationStore(detail = null))
        waitFor("status.message").assertIsDisplayed()
        compose.onNodeWithText("Not found").assertIsDisplayed()
        compose.onNodeWithTag("screen.back").performClick()
        assertEquals(listOf("back"), opened)
    }

    @Test
    fun aBrokenStoreShowsTheFailureWithoutARetry() {
        show(FailingStore())
        waitFor("status.message").assertIsDisplayed()
        compose.onNodeWithTag("status.retry").assertDoesNotExist()
    }

    @Test
    fun theHeaderIsDarkOnlyOverTheHistory() {
        val state = show(FakeStationStore())
        waitFor("station.Q801046")
        assertEquals(false, state().hasDarkHeader(topInset = 100))
        compose.onNodeWithTag("segment.history").performClick()
        compose.waitForIdle()
        assertEquals(true, state().hasDarkHeader(topInset = 100))
        compose.onNodeWithTag("segment.explore").performClick()
        compose.waitForIdle()
        assertEquals(false, state().hasDarkHeader(topInset = 100))
    }

    @Test
    fun theTabsSwapHeaderAndContent() {
        showOverview(StationPreview.content)
        compose.onNodeWithTag("segment.explore").performClick().assertIsSelected()
        compose.onNodeWithText("Explore header").assertIsDisplayed()
        compose.onNodeWithText("0 places").assertIsDisplayed()
        compose.onNodeWithTag("segment.history").performClick().assertIsSelected()
        compose.onNodeWithTag("history.title").assertIsDisplayed()
        compose.onNodeWithTag("segment.overview").performClick().assertIsSelected()
        compose.onNodeWithTag("station.stats").assertIsDisplayed()
    }

    @Test
    fun aStationWithoutHistoryHasNoHistoryTabOrCard() {
        val bare =
            StationContent(StationSample.bare, emptyList(), fact = null, HistorySample.empty, places = emptyList())
        showOverview(bare)
        for (tag in listOf("segment.history", "station.history", "station.nearby", "station.stats", "screenCredits")) {
            compose.onNodeWithTag(tag).assertDoesNotExist()
        }
        compose.onNodeWithTag("segment.explore").assertIsDisplayed()
    }

    @Test
    fun theLinePageOpensFromItsRow() {
        showOverview(StationPreview.content)
        compose.onNodeWithTag("station.line.jr-kyoto.toggle").performScrollTo().performClick()
        compose.onNodeWithTag("station.line.jr-kyoto.page").performScrollTo().performClick()
        assertEquals(listOf("line jr-kyoto"), opened)
        compose.onNodeWithTag("station.line.jr-kyoto.toggle").performScrollTo().performClick()
        compose.waitForIdle()
        compose.onNodeWithTag("station.line.jr-kyoto.page").assertDoesNotExist()
    }

    @Test
    fun theArrowsWalkAlongTheLineAndStopAtItsEnds() {
        showOverview(StationPreview.content)
        compose.onNodeWithTag("station.line.jr-kyoto.toggle").performScrollTo().performClick()
        val position = compose.onNodeWithTag("station.line.jr-kyoto.position")
        position.performScrollTo().assertTextEquals("Stop 2 of 4 on this stretch")
        compose.onNodeWithTag("station.line.jr-kyoto.previous").performClick()
        compose.waitForIdle()
        position.assertTextEquals("Stop 1 of 4 on this stretch")
        compose.onNodeWithTag("station.line.jr-kyoto.previous").assertIsNotEnabled()
        repeat(3) {
            compose.onNodeWithTag("station.line.jr-kyoto.next").performClick()
            compose.waitForIdle()
        }
        position.assertTextEquals("Stop 4 of 4 on this stretch")
        compose.onNodeWithTag("station.line.jr-kyoto.next").assertIsNotEnabled()
        assertEquals(emptyList<String>(), opened)
    }

    @Test
    fun openMapHandsTheStationToAMapsApp() {
        showOverview(StationPreview.content)
        compose.onNodeWithTag("station.openMap").performClick()
        val intent = shadowOf(compose.activity).nextStartedActivity
        assertEquals(Intent.ACTION_VIEW, intent.action)
        assertEquals("geo:34.9858,135.7588?q=34.9858,135.7588(Ky%C5%8Dto%20Station)", intent.dataString)
    }

    @Test
    fun theLinkFallsBackToTheWebMapWhenNoAppTakesIt() {
        val link = MapsLink.of(StationSample.kyotoSummary.coordinate, name = "京都駅")
        val tried = mutableListOf<String>()
        assertEquals(true, link.open { it.startsWith("geo:").also { _ -> tried.add(it) } })
        assertEquals(listOf(link.defaultApp), tried)
        tried.clear()
        assertEquals(true, link.open { it.startsWith("https:").also { _ -> tried.add(it) } })
        assertEquals(listOf(link.defaultApp, link.web), tried)
    }

    @Test
    fun aCuriosityOpensAndCloses() {
        val curiosity = HistoryPage.of(HistorySample.kyoto).curiosities.first()
        compose.setContent { CuriosityCard(curiosity) }
        val text = "history.curiosity.${curiosity.id}.text"
        compose.onNodeWithTag(text).assertDoesNotExist()
        compose.onNodeWithTag("history.curiosity.${curiosity.id}").performClick()
        compose.onNodeWithTag(text).assertIsDisplayed()
        compose.onNodeWithTag("history.curiosity.${curiosity.id}").performClick()
        compose.waitForIdle()
        compose.onNodeWithTag(text).assertDoesNotExist()
    }
}

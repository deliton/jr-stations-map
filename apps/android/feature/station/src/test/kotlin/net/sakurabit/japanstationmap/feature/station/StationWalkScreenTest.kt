package net.sakurabit.japanstationmap.feature.station

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.getBoundsInRoot
import androidx.compose.ui.test.junit4.v2.createComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import androidx.compose.ui.unit.dp
import net.sakurabit.japanstationmap.core.data.HistorySample
import net.sakurabit.japanstationmap.core.data.LineProfile
import net.sakurabit.japanstationmap.core.data.LineStop
import net.sakurabit.japanstationmap.core.data.LocalizedText
import net.sakurabit.japanstationmap.core.data.StationSample
import org.junit.Assert.assertEquals
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [36], qualifiers = "w375dp-h812dp-xxhdpi")
class StationWalkScreenTest {
    @get:Rule
    val compose = createComposeRule()

    private lateinit var journey: StationJourney
    private val opened = mutableListOf<String>()
    private val actions = StationActions.none.copy(onOpenStation = opened::add)
    private val profile = LineProfile(line = StationSample.kyotoLine, stops = StationSample.kyotoLineStops)

    private fun content(stop: LineStop, about: String): StationContent {
        val detail = StationSample.kyoto.copy(summary = stop.station, about = LocalizedText(about, about))
        val line = checkNotNull(StationLineItem.of(profile, stop.station.id))
        val before = StationPreview.lines.drop(1).takeIf { stop.sequence % 2 == 0 }.orEmpty()
        return StationContent(detail, before + line, fact = null, HistorySample.kyoto, places = emptyList())
    }

    private fun show(load: suspend (String) -> StationContent?): () -> JourneyPage {
        val start = content(profile.stops[1], about = "Kyoto")
        compose.setContent {
            val scope = rememberCoroutineScope()
            journey = remember { StationJourney(start, scope, load = load) }
            Box(Modifier.size(width = 375.dp, height = 812.dp)) {
                StationJourneyView(journey, StationSlots(StationExplore.none, actions, 54.dp), isAnimated = false)
            }
        }
        return { journey.pages.single() }
    }

    private fun stripTop(): Float = compose.onNodeWithTag("station.line.jr-kyoto.position").getBoundsInRoot().top.value

    @Test
    fun theNextStationShowsTheLineAtTheSameHeight() {
        val page = show { id -> content(profile.stops.first { it.station.id == id }, about = "Next ".repeat(200)) }
        compose.onNodeWithTag("station.line.jr-kyoto.toggle").performScrollTo().performClick()
        compose.waitForIdle()
        for (next in listOf("Q1071821", "Q1071814", "Q1071821", "Q801046", "Q801061")) {
            compose.onNodeWithTag("station.stop.$next").performScrollTo()
            val before = stripTop()
            compose.onNodeWithTag("station.stop.$next").performClick()
            compose.waitForIdle()
            assertEquals(next, page().content.detail.id)
            assertEquals(before, stripTop(), 1f)
        }
        assertEquals(emptyList<String>(), opened)
    }

    @Test
    fun theArrivingPageTakesTheTouchesWhileTheOldOneDissolves() {
        val page = show { id -> content(profile.stops.first { it.station.id == id }, about = "Next ".repeat(200)) }
        compose.onNodeWithTag("station.line.jr-kyoto.toggle").performScrollTo().performClick()
        compose.waitForIdle()
        compose.onNodeWithTag("station.stop.Q1071821").performScrollTo()
        compose.mainClock.autoAdvance = false
        compose.onNodeWithTag("station.stop.Q1071821").performClick()
        compose.mainClock.advanceTimeUntil(timeoutMillis = 5_000) { journey.pages.last().hasArrived }
        compose.mainClock.advanceTimeByFrame()
        compose.onNodeWithTag("station.line.jr-kyoto.toggle").performClick()
        compose.mainClock.advanceTimeByFrame()
        assertEquals(emptySet<String>(), page().state.openLines)
    }

    @Test
    fun aStationThatDoesNotLoadOpensAsAPageAndTheStripComesBack() {
        show { null }
        compose.onNodeWithTag("station.line.jr-kyoto.toggle").performScrollTo().performClick()
        compose.waitForIdle()
        compose.onNodeWithTag("station.stop.Q1071821").performScrollTo().performClick()
        compose.waitForIdle()
        assertEquals(listOf("Q1071821"), opened)
        val current = compose.onNodeWithTag("station.stop.Q801046").assertIsDisplayed().fetchSemanticsNode()
        assertEquals(true, current.config[SemanticsProperties.Selected])
    }

    @Test
    fun theCardsSwitchTheSection() {
        val page = show { null }
        compose.onNodeWithTag("station.history").performScrollTo().performClick()
        compose.waitForIdle()
        assertEquals(StationSection.History, page().state.section)
        compose.onNodeWithTag("history.title").assertExists()
    }
}

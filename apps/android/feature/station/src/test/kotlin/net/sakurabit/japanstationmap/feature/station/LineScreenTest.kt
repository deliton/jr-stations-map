package net.sakurabit.japanstationmap.feature.station

import androidx.compose.runtime.remember
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.hasTestTag
import androidx.compose.ui.test.junit4.v2.createComposeRule
import androidx.compose.ui.test.onAllNodesWithTag
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollToNode
import net.sakurabit.japanstationmap.core.data.FailingStore
import net.sakurabit.japanstationmap.core.data.LineProfile
import net.sakurabit.japanstationmap.core.data.LineSample
import net.sakurabit.japanstationmap.core.data.LocalizedText
import net.sakurabit.japanstationmap.core.data.StationStore
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [36], qualifiers = "w375dp-h812dp-xxhdpi")
class LineScreenTest {
    @get:Rule
    val compose = createComposeRule()

    private val opened = mutableListOf<String>()
    private val actions =
        StationActions.none.copy(
            onBack = { opened.add("back") },
            onOpenStation = { opened.add("station $it") },
            onOpenLine = { opened.add("line $it") }
        )

    private fun show(id: String, store: StationStore) {
        compose.setContent {
            LineScreen(remember { LineScreenState(id, store) }, actions, isAnimated = false)
        }
    }

    private fun show(profile: LineProfile): String {
        show(profile.line.id, FakeStationStore(profiles = listOf(profile)))
        return "line.${profile.line.id}"
    }

    private fun tap(page: String, tag: String) {
        compose.waitUntil(timeoutMillis = 5_000) { compose.onAllNodesWithTag(page).fetchSemanticsNodes().isNotEmpty() }
        compose.onNodeWithTag(page).performScrollToNode(hasTestTag(tag))
        compose.onNodeWithTag(tag).performClick()
    }

    @Test
    fun aStopOpensItsStation() {
        tap(show(LineSample.nara), "line.stop.Q1044897")
        assertEquals(listOf("station Q1044897"), opened)
    }

    @Test
    fun anotherNameOfTheLineOpensThatLine() {
        tap(show(LineSample.tokaido), "line.stretch.${LineSample.kyotoLine.id}")
        assertEquals(listOf("line ${LineSample.kyotoLine.id}"), opened)
    }

    @Test
    fun theCreditsRowClosesThePage() {
        tap(show(LineSample.nara), "screenCredits")
        compose.onNodeWithTag("screenCredits").assertIsDisplayed()
    }

    @Test
    fun anUnknownLineSaysSoAndBackWorks() {
        show("nowhere", FakeStationStore())
        compose.onNodeWithText("Not found").assertIsDisplayed()
        compose.onNodeWithTag("screen.back").performClick()
        assertEquals(listOf("back"), opened)
    }

    @Test
    fun aBrokenStoreShowsTheFailure() {
        show("nara", FailingStore())
        compose.onNodeWithTag("status.message").assertIsDisplayed()
        compose.onNodeWithTag("status.retry").assertDoesNotExist()
    }

    @Test
    fun aPopularNameListsItsOfficialLinesAndAnOfficialLineItsOtherNames() {
        val popular = LineRelations.of(LineSample.kyoto)
        assertTrue(popular.isPopularName)
        assertEquals(LineSample.kyoto.sections.map { it.line }, popular.rows.map { it.line })
        val official = LineRelations.of(LineSample.tokaido)
        assertFalse(official.isPopularName)
        assertTrue(official.rows.all { it.identifier == "line.stretch.${it.line.id}" })
        assertFalse(LineRelations.exist(LineSample.nara))
    }

    @Test
    fun aSpanNamesItsTwoEnds() {
        val span = LineRelations.span(LocalizedText("京都", "Kyōto"), LocalizedText("大阪", "Ōsaka"))
        assertEquals(LocalizedText("京都 → 大阪", "Kyōto → Ōsaka"), span)
    }

    @Test
    fun rowsKnowWhereTheyStandOnTheRail() {
        assertEquals(LineStopPosition(isFirst = true, isLast = false), LineStopPosition(index = 0, count = 3))
        assertEquals(LineStopPosition(isFirst = false, isLast = false), LineStopPosition(index = 1, count = 3))
        assertEquals(LineStopPosition(isFirst = false, isLast = true), LineStopPosition(index = 2, count = 3))
        assertEquals(LineStopPosition(isFirst = true, isLast = true), LineStopPosition(index = 0, count = 1))
    }
}

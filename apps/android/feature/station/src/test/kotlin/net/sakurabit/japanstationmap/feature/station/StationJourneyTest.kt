package net.sakurabit.japanstationmap.feature.station

import java.io.IOException
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.runTest
import net.sakurabit.japanstationmap.core.data.HistorySample
import net.sakurabit.japanstationmap.core.data.Loadable
import net.sakurabit.japanstationmap.core.data.StationSample
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class StationJourneyTest {
    private val content = StationPreview.content
    private val next = "Q1071821"

    private fun departure(content: StationContent, id: String, steps: Int): StationDeparture {
        val place = content.lines.indexOfFirst { it.id == id }
        val line = content.lines[place]
        val stretch = line.stretch.depart(line.stretch.focus + steps, leaving = true).arrive()
        val stop = checkNotNull(stretch.stop(stretch.focus))
        return StationDeparture(stop, line.copy(stretch = stretch), place, openLines = emptySet())
    }

    private fun TestScope.journey(load: suspend (String) -> StationContent?): StationJourney =
        StationJourney(content, backgroundScope, load = load)

    @Test
    fun leavingNeedsTheStationAndTheHeightOfTheLine() = runTest {
        val departure = departure(content, "jr-kyoto", 1)
        val lost = journey { null }
        assertFalse(StationWalk(lost, lost.pages.first()).leave(departure))
        val journey = journey { content }
        val walk = StationWalk(journey, journey.pages.first())
        val opened = mutableListOf<String>()
        assertFalse(walk.leaveOrOpen(departure, opened::add))
        assertEquals(listOf(next), opened)
        walk.page.pin.tops["jr-kyoto"] = 300.0
        assertTrue(walk.leaveOrOpen(departure, opened::add))
        assertEquals(1, opened.size)
        assertEquals(listOf(0, 1), journey.pages.map { it.id })
        assertEquals(StationArrival("jr-kyoto", 300.0, setOf("jr-kyoto")), journey.pages.last().arrival)
        assertTrue(journey.isChangingPage)
        assertFalse(journey.isFront(journey.pages.last()))
        journey.show(journey.pages.last())
        assertFalse(journey.isChangingPage)
        assertEquals(setOf("jr-kyoto"), journey.pages.single().state.openLines)
    }

    @Test
    fun aStationIsReadOnceFromTheTouchToTheArrival() = runTest {
        val asked = mutableListOf<String>()
        val gate = CompletableDeferred<Unit>()
        val journey = journey {
            asked.add(it)
            gate.await()
            content
        }
        val stop = departure(content, "jr-kyoto", 1).stop
        journey.prepare(stop)
        journey.prepare(stop)
        gate.complete(Unit)
        assertEquals(content, journey.content(stop))
        assertEquals(listOf(next), asked)
        journey.content(stop)
        assertEquals(2, asked.size)
    }

    @Test
    fun aStationThatFailsToLoadIsNoStation() = runTest {
        val journey = journey { throw IOException("The store does not open") }
        assertNull(journey.content(departure(content, "jr-kyoto", 1).stop))
    }

    @Test
    fun theLineYouArriveByKeepsItsPlace() {
        val departure = departure(content, "jr-kyoto", 1)
        val arrived = content.arriving(departure)
        val line = arrived.lines.first()
        assertEquals("jr-kyoto", line.id)
        assertTrue(line.stretch.isHere(line.stretch.focus))
        assertFalse(line.stretch.isLeaving)
        assertEquals(content.ownLineCount, arrived.ownLineCount)
    }

    @Test
    fun aStationWithoutTheLineGetsItAtItsOldPlaceWithoutCountingIt() {
        val departure = departure(content, "nara", 1)
        val bare =
            StationContent(StationSample.bare, emptyList(), fact = null, HistorySample.empty, places = emptyList())
        val arrived = bare.arriving(departure)
        assertEquals(listOf("nara"), arrived.lines.map { it.id })
        assertEquals(0, arrived.ownLineCount)
        val other = bare.copy(lines = content.lines.take(1))
        assertEquals(listOf("jr-kyoto", "nara"), other.arriving(departure).lines.map { it.id })
    }

    @Test
    fun aLineThatWasMovingWhenThePageWentAwayIsBackAtTheStation() {
        val state = StationPageState(content.lines)
        state.setStretch("jr-kyoto", state.stretch("jr-kyoto").depart(2, leaving = true))
        state.returnInterrupted()
        assertEquals(
            content.lines,
            state.lines.map {
                it.copy(stretch = content.lines.first { line -> line.id == it.id }.stretch)
            }
        )
        assertTrue(state.stretch("jr-kyoto").canMove(2))
        assertEquals(1, state.stretch("jr-kyoto").focus)
    }

    @Test
    fun theDepartureTellsWhichLineYouLeaveBy() {
        val state = StationPageState(content.lines, openLines = setOf("nara"))
        val stop = content.lines.last().stretch.stops.last()
        assertEquals(1, state.departure("nara", stop)?.place)
        assertEquals(setOf("nara"), state.departure("nara", stop)?.openLines)
        assertNull(state.departure("none", stop))
        state.setOpen("jr-kyoto", true)
        state.setOpen("nara", false)
        assertEquals(setOf("jr-kyoto"), state.openLines)
    }
}

class StationContentTest {
    private val kyoto = StationSample.kyoto.id

    @Test
    fun loadsTheStationWithItsLinesAndTownFact() = runTest {
        val content = checkNotNull(StationContent.load(kyoto, FakeStationStore()))
        assertEquals(kyoto, content.detail.id)
        assertTrue(content.hasHistory)
        assertFalse(content.hasPlaces)
        assertEquals("下京区", content.fact?.town?.japanese)
        assertEquals(listOf("jr-kyoto"), content.lines.map { it.id })
        assertEquals(1, content.lines.first().stretch.here)
    }

    @Test
    fun theScreenIsLoadedMissingOrFailed() = runTest {
        suspend fun state(store: FakeStationStore?) =
            StationScreenState(kyoto, store, backgroundScope).apply { load() }.journey
        assertTrue(state(FakeStationStore()) is Loadable.Loaded)
        assertEquals(Loadable.Missing, state(FakeStationStore(detail = null)))
        assertEquals(Loadable.Missing, state(null))
        assertEquals(Loadable.Failed, state(FakeStationStore(fails = true)))
    }

    @Test
    fun aScreenThatIsBackDoesNotLoadAgain() = runTest {
        val store = FakeStationStore()
        val state = StationScreenState(kyoto, store, backgroundScope)
        state.load()
        val journey = state.journey
        state.load()
        assertTrue(journey === state.journey)
        assertEquals(1, store.asked.size)
    }

    @Test
    fun eachSectionHasItsOwnCredits() {
        val content = StationPreview.content
        assertEquals(listOf("京都駅", "下京区"), content.credits(StationSection.Overview).sources.map { it.title })
        assertEquals(listOf("京都駅", "下京区"), content.credits(StationSection.History).sources.map { it.title })
        assertTrue(content.credits(StationSection.Explore).sources.isEmpty())
        assertFalse(content.credits(StationSection.Explore).lineShapes)
        assertTrue(content.credits(StationSection.Explore).baseMap)
        assertFalse(content.credits(StationSection.Overview).baseMap)
        val track = StationTrack("a", StationSample.kyotoLine, emptyList())
        assertTrue(content.copy(tracks = listOf(track)).credits(StationSection.Explore).lineShapes)
    }
}

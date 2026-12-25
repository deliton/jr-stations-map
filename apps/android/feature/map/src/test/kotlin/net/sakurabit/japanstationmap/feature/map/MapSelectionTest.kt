package net.sakurabit.japanstationmap.feature.map

import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.launch
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest
import net.sakurabit.japanstationmap.core.data.StationArea
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

@OptIn(ExperimentalCoroutinesApi::class)
class MapSelectionTest {
    private val model = MapSelectionModel(MapFixtures.library)
    private val shown get() = model.selection?.detail?.id

    @Test
    fun theFirstStationIsTheOneNearestTheMapCentre() =
        runTest {
            model.start(MapFixtures.kyotoCentre)
            assertEquals("京都駅", model.selection?.detail?.summary?.name?.japanese)
            assertNotNull(model.selection?.fact)
            assertEquals(MapFixtures.KYOTO, model.selectedId)
            assertFalse(model.isTapped)
        }

    @Test
    fun movingTheMapNeverSelectsAnotherStation() =
        runTest {
            model.start(MapFixtures.kyotoCentre)
            val opened = model.selection
            for (center in listOf(MapFixtures.tokyoCentre, MapFixtures.kyotoCentre, MapFixtures.tokyoCentre)) {
                model.start(center)
                assertEquals(opened, model.selection)
            }
        }

    @Test
    fun onlyATapOrThePositionReplacesTheSelection() =
        runTest {
            val late = MapSelectionModel(null)
            late.attach(MapFixtures.library)
            late.attach(null)
            late.pick(MapFixtures.KYOTO)
            late.start(MapFixtures.tokyoCentre)
            assertEquals(MapFixtures.KYOTO, late.selection?.detail?.id)
            late.pick(MapFixtures.TOKYO)
            assertEquals(MapFixtures.TOKYO, late.selection?.detail?.id)
            assertTrue(late.isTapped)
            late.arrive(MapFixtures.YURAKUCHO)
            assertFalse(late.isTapped)
            late.start(MapFixtures.tokyoCentre)
            assertEquals(MapFixtures.YURAKUCHO, late.selection?.detail?.id)
        }

    @Test
    fun theMarkedStationIsTheOneOnTheSheetWithItsLines() =
        runTest {
            assertNull(model.marked)
            model.start(MapFixtures.kyotoCentre)
            val marked = checkNotNull(model.marked)
            assertEquals(5, marked.hub(MapFixtures.KYOTO)?.lines?.size)
            assertNull(marked.hub(MapFixtures.TOKYO))
            assertEquals(model.selection?.detail?.summary?.coordinate, marked.coordinate)
            assertEquals("京都", marked.name.japanese)
        }

    @Test
    fun aLineRunByTwoOperatorsIsNamedOnce() =
        runTest {
            val inotani = checkNotNull(MapFixtures.library.station("Q5357888"))
            assertEquals(2, inotani.lines.size)
            assertEquals(listOf("高山本線"), SelectedStation.of(inotani).lines.map { it.name.japanese })
        }

    @Test
    fun theSheetKnowsWhetherAStationHasPlacesNearby() =
        runTest {
            model.pick(MapFixtures.KYOTO)
            assertEquals(true, model.selection?.hasPlaces)
            model.pick("Q7813757")
            assertEquals(false, model.selection?.hasPlaces)
        }

    @Test
    fun withoutDataNothingIsSelected() =
        runTest {
            for (store in listOf(null, FailingStore())) {
                val empty = MapSelectionModel(store)
                empty.start(MapFixtures.kyotoCentre)
                empty.pick(MapFixtures.KYOTO)
                assertNull(empty.selection)
                assertNull(empty.selectedId)
            }
        }

    @Test
    fun aStationWithoutATownFactClosesTheAreaSheet() =
        runTest {
            val townless = MapSelectionModel(TownlessStore())
            townless.toggleArea()
            townless.pick(MapFixtures.KYOTO)
            assertNull(townless.selection?.fact)
            assertFalse(townless.showsArea)
        }

    @Test
    fun theFirstStationStillLoadingDoesNotReplaceATappedOne() =
        runTest {
            val slow = MapSelectionModel(SlowStationStore(MapFixtures.KYOTO))
            val opening = launch { slow.arrive(MapFixtures.KYOTO) }
            runCurrent()
            assertEquals(MapFixtures.KYOTO, slow.selectedId)
            slow.pick(MapFixtures.TOKYO)
            opening.join()
            assertEquals(MapFixtures.TOKYO, slow.selectedId)
            assertEquals(MapFixtures.TOKYO, slow.selection?.detail?.id)
        }

    @Test
    fun aDeselectedStationStaysOffUntilATapOrThePosition() =
        runTest {
            model.start(MapFixtures.kyotoCentre)
            model.toggleArea()
            model.deselect()
            assertNull(model.selection)
            assertNull(model.selectedId)
            assertFalse(model.showsArea)
            model.start(MapFixtures.tokyoCentre)
            assertNull(model.selection)
            model.pick(MapFixtures.TOKYO)
            assertEquals(MapFixtures.TOKYO, shown)
            model.deselect()
            model.arrive(MapFixtures.YURAKUCHO)
            assertEquals(MapFixtures.YURAKUCHO, shown)
        }

    @Test
    fun aStationStillLoadingDoesNotComeBackAfterADeselect() =
        runTest {
            val slow = MapSelectionModel(SlowStationStore(MapFixtures.TOKYO))
            slow.start(MapFixtures.kyotoCentre)
            val tap = launch { slow.pick(MapFixtures.TOKYO) }
            runCurrent()
            slow.deselect()
            tap.join()
            assertNull(slow.selection)
            assertNull(slow.selectedId)
        }

    @Test
    fun everyDismissedSheetIsFollowedByANewOne() {
        model.closeArea()
        assertEquals(0, model.dismissals)
        model.toggleArea()
        model.closeArea()
        assertEquals(1, model.dismissals)
        model.deselect()
        assertEquals(2, model.dismissals)
    }

    @Test
    fun aPlaceClosesTheAreaAndAStationClosesThePlace() =
        runTest {
            val area = StationArea(MapFixtures.region(0.05))
            val project = projection(area)
            model.places.load(area)
            model.places.arrange(PinSurroundings(), project)
            val pin =
                model.places.pins
                    .first()
            model.toggleArea()
            model.togglePlace(pin.id, project)
            assertFalse(model.showsArea)
            assertEquals(pin, model.places.selected)
            model.select(MapFixtures.KYOTO)
            assertNull(model.places.selected)
            model.togglePlace(pin.id, project)
            model.toggleArea()
            assertNull(model.places.selected)
            assertTrue(model.showsArea)
        }
}

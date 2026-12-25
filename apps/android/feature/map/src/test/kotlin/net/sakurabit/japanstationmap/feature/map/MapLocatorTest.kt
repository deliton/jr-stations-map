package net.sakurabit.japanstationmap.feature.map

import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.runTest
import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.location.LocationAccess
import net.sakurabit.japanstationmap.core.location.LocationEvent
import net.sakurabit.japanstationmap.core.location.LocationModel
import net.sakurabit.japanstationmap.core.location.LocationSource
import net.sakurabit.japanstationmap.core.location.UserFix
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class MapLocatorTest {
    private val library = MapFixtures.library
    private val picker = MapSelectionModel(library)
    private val locator = MapLocator()
    private val nara = UserFix(Coordinate(34.6803, 135.8190), 10.0)
    private val yurakucho = UserFix(Coordinate(35.6745, 139.7628), 10.0)
    private val approximate = nara.copy(accuracyMeters = 3000.0)
    private val isOnKyoto get() = locator.move.region == StationMapDefaults.start
    private val shown get() = picker.selection?.detail?.summary?.name?.japanese

    private class Source(
        override var access: LocationAccess,
    ) : LocationSource {
        override var onEvent: ((LocationEvent) -> Unit)? = null
        var asks = 0

        override fun ask() {
            asks += 1
        }

        override fun start() = Unit

        override fun stop() = Unit
    }

    private fun TestScope.location(fix: UserFix?): LocationModel {
        val model = LocationModel(Source(LocationAccess.Allowed), backgroundScope)
        fix?.let { model.receive(LocationEvent.Fix(it)) }
        return model
    }

    private suspend fun update(fix: UserFix?) = locator.update(fix, library, picker)

    @Test
    fun theMapOpensOnTheNearestStation() =
        runTest {
            update(nara)
            assertEquals("奈良駅", shown)
            assertEquals(picker.selection?.detail?.id, locator.nearestId)
            val region = locator.move.region
            assertNear(34.680661, region.center.latitude, 0.0001)
            assertEquals(MapFraming.CLOSEST, region.latitudeSpan, 0.0)
            assertFalse(locator.move.glides)
            assertNull(locator.notice)
        }

    @Test
    fun withoutAPositionTheMapStaysOnKyoto() =
        runTest {
            update(null)
            locator.update(nara, null, picker)
            locator.update(nara, FailingStore(), picker)
            assertTrue(isOnKyoto)
            assertNull(locator.nearestId)
            assertNull(picker.selection)
        }

    @Test
    fun farFromEveryStationTheMapStaysOnKyotoAndTheButtonSaysWhy() =
        runTest {
            val far = listOf(26.2124 to 127.6792, 35.18 to 129.08, -23.55 to -46.63)
            for ((latitude, longitude) in far) {
                val fix = UserFix(Coordinate(latitude, longitude), 10.0)
                locator.notice = null
                update(fix)
                assertTrue(isOnKyoto)
                assertNull(locator.notice)
                assertNull(locator.nearestId)
                locator.locate(location(fix), library, picker)
                assertTrue(isOnKyoto)
                assertEquals(LocationNotice.Far, locator.notice)
            }
        }

    @Test
    fun aStationTappedFirstOrAMovedMapStaysWhereItIs() =
        runTest {
            picker.pick(MapFixtures.KYOTO)
            update(nara)
            update(yurakucho)
            assertTrue(isOnKyoto)
            assertEquals(MapFixtures.KYOTO, picker.selectedId)
            val moved = MapLocator().apply { isMovedByHand = true }
            moved.update(nara, library, MapSelectionModel(library))
            assertEquals(StationMapDefaults.start, moved.move.region)
        }

    @Test
    fun anotherRoughPositionDoesNotMoveTheMapAgain() =
        runTest {
            update(approximate)
            val opened = checkNotNull(picker.selectedId)
            update(yurakucho.copy(accuracyMeters = 3000.0))
            assertEquals(opened, picker.selectedId)
        }

    @Test
    fun aRoughFirstPositionIsCorrectedOnceAndThenTheMapStays() =
        runTest {
            val rough = UserFix(Coordinate(34.7106, 135.8104), 3000.0)
            update(rough)
            assertEquals("平城山駅", shown)
            assertTrue(locator.move.region.latitudeSpan > MapFraming.CLOSEST)
            update(rough)
            update(nara)
            assertEquals("奈良駅", shown)
            update(yurakucho)
            assertEquals("奈良駅", shown)
            assertEquals(MapFixtures.YURAKUCHO, locator.nearestId)
        }

    @Test
    fun aBetterPositionDoesNotBringBackADeselectedStation() =
        runTest {
            update(approximate)
            assertNotNull(picker.selection)
            picker.deselect()
            update(nara)
            assertNull(picker.selection)
            locator.locate(location(nara), library, picker)
            assertEquals("奈良駅", shown)
        }

    @Test
    fun theButtonGoesBackToThePersonEveryTime() =
        runTest {
            val location = location(yurakucho)
            picker.pick(MapFixtures.KYOTO)
            locator.locate(location, library, picker)
            assertFalse(picker.isTapped)
            assertEquals(MapFixtures.YURAKUCHO, picker.selection?.detail?.id)
            val first = locator.move
            assertNear(yurakucho.coordinate.latitude, first.region.center.latitude, 0.0001)
            assertTrue(first.glides)
            locator.locate(location, library, picker)
            assertEquals(first.number + 1, locator.move.number)
        }

    @Test
    fun withThePermissionOffTheButtonPointsToSettings() =
        runTest {
            val source = Source(LocationAccess.Denied)
            locator.locate(LocationModel(source, backgroundScope), library, picker)
            assertEquals(LocationNotice.Off, locator.notice)
            assertEquals(0, source.asks)
            assertTrue(isOnKyoto)
        }

    @Test
    fun theButtonAsksFirstAndMovesWhenThePositionArrives() =
        runTest {
            val source = Source(LocationAccess.Undecided)
            locator.locate(LocationModel(source, backgroundScope), library, picker)
            assertEquals(1, source.asks)
            assertTrue(isOnKyoto)
            update(yurakucho)
            assertEquals(MapFixtures.YURAKUCHO, picker.selection?.detail?.id)
            locator.fail()
            assertNull(locator.notice)
        }

    @Test
    fun aFailureIsOnlyShownToSomeoneWaiting() =
        runTest {
            locator.fail()
            assertNull(locator.notice)
            locator.locate(location(null), library, picker)
            locator.fail()
            assertEquals(LocationNotice.Unknown, locator.notice)
        }
}

package net.sakurabit.japanstationmap.core.location

import net.sakurabit.japanstationmap.core.data.Coordinate
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class UserFixTest {
    private fun reading(
        accuracy: Double?,
        age: Double = 0.0,
    ) = LocationReading(Coordinate(35.0, 135.0), accuracy, age)

    @Test
    fun oldAndInvalidPositionsAreIgnored() {
        assertNotNull(UserFix.from(reading(12.0)))
        assertNotNull(UserFix.from(reading(12.0, 300.0)))
        assertNull(UserFix.from(reading(null)))
        assertNull(UserFix.from(reading(-1.0)))
        assertNull(UserFix.from(reading(12.0, 3600.0)))
    }

    @Test
    fun smallMovesDoNotCountAsANewPosition() {
        val here = LocationFixtures.nara
        assertTrue(here.changes(null))
        assertFalse(UserFix(Coordinate(34.68032, 135.8190), 10.0).changes(here))
        assertTrue(UserFix(Coordinate(34.6805, 135.8190), 10.0).changes(here))
        assertTrue(UserFix(here.coordinate, 4.0).changes(here))
        assertTrue(LocationFixtures.approximate.changes(here))
    }

    @Test
    fun onlyAnExactPositionHasASpot() {
        assertEquals(LocationFixtures.nara.coordinate, LocationFixtures.nara.spot)
        assertNull(LocationFixtures.approximate.spot)
    }

    @Test
    fun aRoughPositionDoesNotReplaceAGoodOneUntilTheGoodOneIsOld() {
        var clock = 100_000L
        val filter = FixFilter { clock }
        val rough = LocationFixtures.nara.copy(accuracyMeters = 40.0)
        assertTrue(filter.admits(LocationFixtures.approximate))
        assertTrue(filter.admits(LocationFixtures.nara))
        assertFalse(filter.admits(rough))
        assertTrue(filter.admits(LocationFixtures.nara.copy(accuracyMeters = 30.0)))
        assertTrue(filter.admits(LocationFixtures.nara))
        clock += FixFilter.HOLD_MILLIS
        assertTrue(filter.admits(rough))
        assertTrue(filter.admits(LocationFixtures.nara))
        filter.forget()
        assertTrue(filter.admits(rough))
    }
}

package net.sakurabit.japanstationmap.core.location

import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.TravelDistance
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Test

class StationTripTest {
    private val tokyo = Coordinate(35.681236, 139.767125)

    @Test
    fun theWalkCountsStreetsNotAStraightLine() {
        val walks = mapOf(0.0 to 1, 66.0 to 1, 67.0 to 2, 420.0 to 7, 4000.0 to 60, 4001.0 to 61)
        for ((meters, minutes) in walks) {
            assertEquals("$meters", minutes, StationTrip.minutes(meters))
        }
    }

    @Test
    fun aStationCloseByHasItsDistanceAndWalk() {
        val trip = StationTrip.between(LocationFixtures.yurakucho, tokyo)
        assertEquals(StationTrip(TravelDistance.Meters(840.0), 13), trip)
    }

    @Test
    fun aStationTooFarToWalkToHasOnlyItsDistance() {
        val trip = StationTrip.between(LocationFixtures.nara, tokyo)
        assertNotNull(trip)
        assertNull(trip?.walkMinutes)
    }

    @Test
    fun aRoughPositionGivesNoWalkTime() {
        val nearby = Coordinate(34.7103, 135.8190)
        assertEquals(51, StationTrip.between(LocationFixtures.nara, nearby)?.walkMinutes)
        val trip = StationTrip.between(LocationFixtures.approximate, nearby)
        assertNotNull(trip)
        assertNull(trip?.walkMinutes)
    }

    @Test
    fun withoutAPositionThereIsNoTrip() {
        assertNull(StationTrip.between(null, tokyo))
        assertNull(StationTrip.between(LocationFixtures.saoPaulo, tokyo))
    }

    @Test
    fun distancesAreRoundedToWhatHelps() {
        val distances =
            mapOf(
                4.0 to TravelDistance.Meters(0.0),
                424.0 to TravelDistance.Meters(420.0),
                994.0 to TravelDistance.Meters(990.0),
                996.0 to TravelDistance.RoughKilometers(1.0),
                1240.0 to TravelDistance.RoughKilometers(1.2),
                9960.0 to TravelDistance.RoughKilometers(10.0),
                370_400.0 to TravelDistance.RoughKilometers(370.0),
            )
        for ((meters, distance) in distances) {
            assertEquals("$meters", distance, distanceAway(meters))
        }
    }

    @Test
    fun distancesAreLeftOutWhenTheyWouldMislead() {
        val narayama = Coordinate(34.710697, 135.810489)
        val nara = Coordinate(34.680661, 135.819022)
        assertEquals(TravelDistance.Meters(40.0), userDistance(LocationFixtures.nara, nara))
        assertNull(userDistance(LocationFixtures.approximate, nara))
        assertEquals(TravelDistance.RoughKilometers(3.5), userDistance(LocationFixtures.approximate, narayama))
        assertNull(userDistance(LocationFixtures.saoPaulo, narayama))
        assertNull(userDistance(null, narayama))
        assertNull(userDistance(LocationFixtures.nara, null))
    }
}

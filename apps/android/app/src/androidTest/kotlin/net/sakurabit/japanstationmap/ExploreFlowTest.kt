package net.sakurabit.japanstationmap

import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.hasTestTag
import androidx.test.ext.junit.runners.AndroidJUnit4
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class ExploreFlowTest {
    @get:Rule
    val phone = Phone()

    private fun explore(station: String) {
        phone.start("station/$station")
        phone.see("station.$station")
        phone.tap("segment.explore")
        phone.see("explore")
    }

    private fun card(id: String) = phone.words(phone.reach("placeCard.$id"))

    @Test
    fun theMapNamesTheStationAndItsPlaces() {
        explore("Q801046")
        val map = phone.see("explore.map").fetchSemanticsNode().config
        assertEquals(listOf("Map of Kyōto Station"), map[SemanticsProperties.ContentDescription])
        assertTrue("Higashi Hongan-ji" in map[SemanticsProperties.StateDescription])
        phone.read("Things to do")
        phone.shoot("explore", settle = 6_000)
    }

    @Test
    fun kyotoFiltersItsPlacesByCategory() {
        explore("Q801046")
        phone.see("placeCard.Q1201304")
        phone.reach("filter.food")
        phone.tap("filter.food")
        phone.see("placeCard.osm:node/5504886325")
        phone.gone("placeCard.Q1201304")
        phone.shoot("explore-food")
        phone.tap("filter.all")
        phone.see("placeCard.Q1201304")
    }

    @Test
    fun theCreditsAtTheEndNameOpenStreetMapOnce() {
        explore("Q801046")
        val credits = phone.credits().filter { "© OpenStreetMap contributors" in it }
        assertEquals(1, credits.size)
        assertTrue("ODbL" in credits.first())
        phone.shoot("explore-credits")
    }

    @Test
    fun aRideShowsItsStopsAndTheStationToWalkFrom() {
        explore("Q801046")
        val inari = card("Q714828")
        assertTrue(inari, "2 stops" in inari && "4 min walk from Inari Station" in inari)
    }

    @Test
    fun aStationWithOutingsFiltersThemAsLeisure() {
        explore("Q899411")
        phone.see("placeCard.Q126123721")
        phone.reach("filter.leisure")
        phone.tap("filter.leisure")
        assertTrue("Onsen" in card("Q11528535"))
        phone.gone("placeCard.Q126123721")
    }

    @Test
    fun aStationWithNothingCloseSaysHowFarItsPlacesAre() {
        explore("Q7402725")
        val castle = card("Q11584366")
        assertTrue(castle, "41 min" in castle)
        val beach = card("Q120634798")
        assertTrue(beach, "1 stop" in beach && "5 min walk from Mizushiri Station" in beach)
    }

    @Test
    fun anIslandIsAFerryAwayAndNotAWalk() {
        explore("Q875417")
        assertTrue("10 min by ferry" in card("Q191763"))
        phone.tap("placeCard.Q191763")
        phone.see("place.Q191763")
        assertTrue("10 min by ferry" in phone.words(phone.reach("place.station.Q875417")))
    }

    @Test
    fun aStationWithNothingInReachSaysSo() {
        explore("Q7813757")
        phone.see("explore.empty")
        assertFalse(phone.has(hasTestTag("filter.all")))
    }

    @Test
    fun aCardOpensItsPlaceAndBackReturnsToTheSameSpot() {
        explore("Q801046")
        phone.reach("placeCard.Q714828")
        val before = phone.see("placeCard.Q714828").fetchSemanticsNode().boundsInRoot
        phone.tap("placeCard.Q714828")
        phone.see("place.Q714828")
        phone.tap("screen.back")
        val card = phone.see("placeCard.Q714828")
        card.assertIsDisplayed()
        assertEquals(before, card.fetchSemanticsNode().boundsInRoot)
    }
}

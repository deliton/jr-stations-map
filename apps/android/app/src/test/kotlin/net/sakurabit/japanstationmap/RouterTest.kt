package net.sakurabit.japanstationmap

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class RouterTest {
    @Test
    fun pathsRoundTrip() {
        val routes = mapOf(
            "station/Q801046" to Route.Station("Q801046"),
            "nearby/Q801046" to Route.Nearby("Q801046"),
            "place/osm:node/5504886325" to Route.Place("osm:node/5504886325"),
            "line/Q1157044-jr-west" to Route.Line("Q1157044-jr-west"),
            "credits" to Route.Credits
        )
        for ((path, route) in routes) {
            assertEquals(route, Route.of(path))
            assertEquals(path, route.path)
        }
    }

    @Test
    fun unknownPathsAreNoRoute() {
        for (path in listOf("", "station", "station/", "town/Q1", "/Q1", "credits/Q1", "credit")) {
            assertNull(path, Route.of(path))
        }
    }

    @Test
    fun openingPushesOnceAndClosesSearch() {
        val router = Router()
        router.search()
        assertTrue(router.isSearching)
        router.open(Route.Station("a"))
        router.open(Route.Station("a"))
        assertEquals(listOf(Route.Station("a")), router.path)
        assertFalse(router.isSearching)
        router.open(Route.Line("b"))
        router.back()
        assertEquals(listOf(Route.Station("a")), router.path)
    }

    @Test
    fun theSameScreenTwiceOnTheStackHasTwoEntries() {
        val router = Router(Route.Station("a"))
        router.open(Route.Line("b"))
        router.open(Route.Station("a"))
        assertEquals(3, router.entries.map { it.key }.toSet().size)
    }

    @Test
    fun homeClearsEverything() {
        val router = Router(Route.Place("p"))
        router.open(Route.Station("s"))
        router.search()
        router.closeSearch()
        assertFalse(router.isSearching)
        router.search()
        router.home()
        assertTrue(router.path.isEmpty())
        assertFalse(router.isSearching)
        router.back()
        assertTrue(router.path.isEmpty())
    }
}

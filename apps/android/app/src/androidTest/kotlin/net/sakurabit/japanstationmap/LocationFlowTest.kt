package net.sakurabit.japanstationmap

import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.performTextInput
import androidx.test.ext.junit.runners.AndroidJUnit4
import net.sakurabit.japanstationmap.core.data.Coordinate
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class LocationFlowTest {
    @get:Rule
    val phone = Phone()

    private fun open(place: Coordinate, station: String) {
        phone.stand(place)
        phone.start(onboarding = Onboarding.Pending)
        phone.tap("onboarding.continue")
        phone.allowLocation()
        named(station)
    }

    private fun named(station: String) = phone.until("$station in the sheet", seconds = 30) {
        phone.tagged("map.sheet.name").isNotEmpty() && phone.words("map.sheet.name") == station
    }

    private fun drag(dp: Int): Offset {
        val start = Offset(if (dp > 0) 60f else 340f, 330f) * phone.density
        phone.finger.drag(start, Offset(dp * phone.density, 0f))
        return phone.rest { phone.frame(YURAKUCHO) }.center
    }

    @Test
    fun theMapOpensOnTheNearestStation() {
        open(tokyo, "Yūrakuchō Station")
        phone.see("map.sheet.nearest")
        phone.see("map.user")
        assertTrue(phone.words("map.sheet.trip"), "min walk" in phone.words("map.sheet.trip"))
        assertTrue(phone.frame("map.locate").bottom <= phone.frame("map.sheet").top)
        phone.shoot("location-nearest", settle = 5_000)
        phone.tap("home.search")
        phone.see("search.field").performTextInput("tokyo station")
        phone.see(hasText("800 m", substring = true))
    }

    @Test
    fun onlyATapSelectsAnotherStation() {
        open(tokyo, "Yūrakuchō Station")
        val first = phone.rest { phone.frame(YURAKUCHO) }.center
        val moved = drag(70)
        assertTrue("from $first to $moved", moved.x - first.x > 30 * phone.density)
        named("Yūrakuchō Station")
        phone.finger.tap(phone.frame(SHIMBASHI).center)
        named("Shimbashi Station")
        val after = phone.rest { phone.frame(YURAKUCHO) }.center
        assertTrue("the tap moved the map from $moved to $after", (after - moved).getDistance() < 4 * phone.density)
        val back = drag(-90)
        assertTrue("from $after to $back", after.x - back.x > 40 * phone.density)
        named("Shimbashi Station")
        phone.finger.tap(back)
        named("Yūrakuchō Station")
    }

    @Test
    fun theLocationButtonComesBackEveryTime() {
        open(tokyo, "Yūrakuchō Station")
        phone.rest { phone.frame(YURAKUCHO) }
        phone.finger.tap(phone.frame(SHIMBASHI).center)
        named("Shimbashi Station")
        phone.tap("map.locate")
        named("Yūrakuchō Station")
        val first = phone.rest { phone.frame(YURAKUCHO) }.center
        val away = drag(70)
        assertTrue("from $first to $away", away.x - first.x > 30 * phone.density)
        phone.tap("map.locate")
        val second = phone.rest { phone.frame(YURAKUCHO) }.center
        assertTrue("$first and then $second", (second - first).getDistance() < 10 * phone.density)
    }

    @Test
    fun farFromJapanTheMapStaysOnKyotoAndTheButtonExplains() {
        open(Coordinate(-23.55, -46.63), "Kyōto Station")
        phone.tap("map.locate")
        phone.readsDialog("No JR station near you")
        phone.shoot("location-far")
        phone.pressDialog("Close")
        assertEquals("Kyōto Station", phone.words("map.sheet.name"))
    }

    private companion object {
        const val YURAKUCHO = "map.station.Q801655"
        const val SHIMBASHI = "map.station.Q801436"
        val tokyo = Coordinate(35.6745, 139.7628)
    }
}

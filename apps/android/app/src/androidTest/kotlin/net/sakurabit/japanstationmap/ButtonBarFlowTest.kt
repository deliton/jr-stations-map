package net.sakurabit.japanstationmap

import android.graphics.Bitmap
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.test.hasTestTag
import androidx.compose.ui.test.performTouchInput
import androidx.compose.ui.test.swipeUp
import androidx.test.ext.junit.runners.AndroidJUnit4
import net.sakurabit.japanstationmap.core.design.JRColor
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

private const val LINE = 3
private const val SWIPES = 40

@RunWith(AndroidJUnit4::class)
class ButtonBarFlowTest {
    @get:Rule
    val phone = Phone()

    private val pages = mapOf(
        "station/Q801046" to "station.Q801046",
        "place/Q1046403" to "place.Q1046403",
        "line/Q1157044-jr-west" to "line.Q1157044-jr-west",
        "credits" to "credits"
    )

    @After
    fun asItWas() {
        phone.darken(isOn = false)
        phone.navigate(withButtons = true)
    }

    private fun colorsAboveTheButtons(picture: Bitmap): Set<Int> {
        val top = picture.height - phone.buttonBar() + LINE
        return (0 until picture.width).map { picture.getPixel(it, top) }.toSet()
    }

    private fun visit(route: String, name: String) {
        phone.start(route, extras = phone.drawnPhotos())
        phone.see(pages.getValue(route))
        phone.shoot(name, settle = 3_000)
    }

    private fun showsNoTextBehindTheButtons(route: String, ground: Long, name: String) {
        visit(route, name)
        assertEquals(route, setOf(ground.toInt()), colorsAboveTheButtons(phone.picture()))
        phone.close()
    }

    @Test
    fun noPageRunsBehindTheButtons() {
        for (route in pages.keys) {
            val name = "buttons-${route.substringBefore('/')}"
            showsNoTextBehindTheButtons(route, JRColor.BgPage.light, name)
        }
    }

    @Test
    fun noDarkPageRunsBehindTheButtons() {
        phone.darken(isOn = true)
        for (route in pages.keys) {
            val name = "buttons-${route.substringBefore('/')}-dark"
            showsNoTextBehindTheButtons(route, JRColor.BgPage.dark, name)
        }
    }

    private fun endOf(page: String): Rect {
        var last: Rect? = null
        repeat(SWIPES) {
            phone.see(page).performTouchInput { swipeUp() }
            phone.compose.waitForIdle()
            if (phone.has(hasTestTag("screenCredits.toggle"))) {
                val now = phone.rest { phone.frame("screenCredits.toggle") }
                if (now == last) return now
                last = now
            }
        }
        error("$page has no end")
    }

    @Test
    fun theEndOfEveryPageStandsAboveTheButtons() {
        for ((route, page) in pages - "credits") {
            val name = "buttons-${route.substringBefore('/')}"
            visit(route, name)
            val end = endOf(page).bottom
            phone.shoot("$name-end")
            val glass = phone.picture().height
            assertTrue("$route ends at $end of $glass", end <= glass - phone.buttonBar())
            phone.close()
        }
    }

    @Test
    fun withoutButtonsThePageRunsToTheEdge() {
        phone.navigate(withButtons = false)
        visit("place/Q1046403", "gestures-place")
        val colors = colorsAboveTheButtons(phone.picture())
        assertTrue("only $colors at the edge", colors.size > 1)
    }
}

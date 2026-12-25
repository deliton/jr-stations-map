package net.sakurabit.japanstationmap

import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.test.hasTestTag
import androidx.test.ext.junit.runners.AndroidJUnit4
import kotlin.math.abs
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class SheetFlowTest {
    @get:Rule
    val phone = Phone()

    private fun open(): Rect {
        phone.start()
        phone.see("map.sheet.name", seconds = 30)
        phone.see(KYOTO)
        phone.rest { phone.frame(KYOTO) }
        return phone.rest { phone.frame("map.sheet") }
    }

    private fun pull(tag: String, dp: Int, height: Float = 0.5f) {
        val frame = phone.frame(tag)
        val start = Offset(frame.center.x, frame.top + frame.height * height)
        phone.finger.drag(start, Offset(0f, dp * phone.density))
    }

    private fun near(expected: Rect, found: Rect, message: String) = assertTrue(
        "$message: $expected, $found",
        abs(expected.center.x - found.center.x) <= 2 * phone.density &&
            abs(expected.center.y - found.center.y) <= 2 * phone.density
    )

    @Test
    fun pullingTheSheetUpOpensTheStation() {
        val before = open()
        pull("map.sheet.name", dp = -320)
        phone.see("station.Q801046")
        phone.tap("screen.back")
        phone.gone("station.Q801046")
        assertEquals(before, phone.rest { phone.frame("map.sheet") })
        phone.tap("map.sheet.open")
        phone.see("station.Q801046")
    }

    @Test
    fun aShortPullBringsTheSheetBackAndPressesNoButton() {
        val before = open()
        val map = phone.frame(KYOTO)
        for ((tag, dp) in listOf("map.sheet.nearby" to -50, "map.sheet.open" to 35, "map.sheet.lines" to -50)) {
            pull(tag, dp)
            assertEquals("$tag $dp", before, phone.rest { phone.frame("map.sheet") })
            assertTrue(phone.isSelected(KYOTO))
            assertFalse(phone.has(hasTestTag("station.Q801046")))
        }
        near(map, phone.frame(KYOTO), "the map moved under the sheet")
    }

    @Test
    fun pullingTheSheetDownLeavesNoStationSelected() {
        val before = open()
        val map = phone.frame(KYOTO)
        pull("map.sheet.name", dp = 130)
        phone.gone("map.sheet")
        assertFalse(phone.isSelected(KYOTO))
        near(map, phone.rest { phone.frame(KYOTO) }, "the map moved")
        phone.shoot("sheet-none")
        phone.finger.drag(Offset(80f, 330f) * phone.density, Offset(80 * phone.density, 0f))
        val moved = phone.rest { phone.frame(KYOTO) }
        assertTrue("the drag did not move the map", moved.center.x - map.center.x > 40 * phone.density)
        assertFalse(phone.has(hasTestTag("map.sheet")))
        phone.finger.tap(moved.center)
        phone.see("map.sheet.name")
        assertTrue(phone.isSelected(KYOTO))
        assertEquals(before, phone.rest { phone.frame("map.sheet") })
    }

    @Test
    fun theAreaChipShowsTheTownFactWithItsCredit() {
        open()
        phone.tap("map.area.chip")
        phone.see("map.area")
        phone.tap("screenCredits.toggle")
        phone.see("screenCredits.list")
        assertEquals(1, phone.tagged("credit.text").size)
        phone.shoot("sheet-area")
        phone.tap("map.area.close")
        phone.see("map.sheet.name")
    }

    @Test
    fun pullingTheTownFactDownGoesBackToTheStation() {
        open()
        phone.tap("map.area.chip")
        phone.see("map.area")
        phone.rest { phone.frame("map.area") }
        pull("map.area", dp = 150, height = 0.3f)
        phone.gone("map.area")
        phone.see("map.sheet.name")
        assertTrue(phone.isSelected(KYOTO))
    }

    @Test
    fun withLargeTextTheTownFactScrollsUnderItsCloseButton() {
        phone.write(scale = 2f)
        open()
        phone.tap("map.area.chip")
        phone.see("map.area")
        val area = phone.rest { phone.frame("map.area") }
        phone.reach("screenCredits.toggle")
        phone.tap("screenCredits.toggle")
        phone.reach("credit.text")
        val source = phone.rest { phone.frame("credit.text") }
        assertTrue("$source under $area", source.bottom <= phone.frame("map.area").bottom)
        phone.shoot("sheet-area-large-text")
        phone.tap("map.area.close")
        phone.see("map.sheet.name")
    }

    @Test
    fun whatsNearbyOpensTheExploreSection() {
        open()
        phone.see("map.sheet.lines")
        phone.tap("map.sheet.nearby")
        phone.see("station.Q801046")
        phone.see("explore.header")
        assertTrue(phone.isSelected("segment.explore"))
        phone.tap("screen.back")
        phone.see("map.sheet.name")
    }

    @Test
    fun theSheetReachesTheBottomOfTheScreen() {
        open()
        val picture = phone.picture()
        for (up in listOf(1, 7, 13)) {
            val row = (0 until picture.width step 8).map { picture.getPixel(it, picture.height - up) }
            val white = row.count { it == 0xFFFFFFFF.toInt() }
            assertTrue("$white of ${row.size} are white $up pixels up", white > row.size * 0.8)
        }
    }

    private companion object {
        const val KYOTO = "map.station.Q801046"
    }
}

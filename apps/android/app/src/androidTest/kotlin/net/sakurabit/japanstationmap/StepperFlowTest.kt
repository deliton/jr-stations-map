package net.sakurabit.japanstationmap

import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.test.assertIsEnabled
import androidx.compose.ui.test.assertIsNotEnabled
import androidx.compose.ui.test.hasTestTag
import androidx.compose.ui.test.onLast
import androidx.compose.ui.test.performClick
import androidx.test.ext.junit.runners.AndroidJUnit4
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class StepperFlowTest {
    @get:Rule
    val phone = Phone()

    private fun open(line: String, station: String, language: String = "en") {
        phone.start("station/$station", language = language)
        phone.see("station.$station")
        phone.reach("station.line.$line.toggle")
        phone.tap("station.line.$line.toggle")
        phone.reach("station.line.$line.position")
        phone.reach("station.line.$line.page")
        phone.rest { phone.frame("station.line.$line.next") }
    }

    private fun position(line: String) = phone.words("station.line.$line.position")

    private fun reaches(stop: Int, line: String) =
        phone.until("stop $stop on $line") { position(line).startsWith("Stop $stop of") }

    private fun dot(station: String): Offset {
        val stop = phone.frame("station.stop.$station")
        return Offset(stop.center.x, stop.top + 22 * phone.density)
    }

    private fun staysInPlace(line: String, station: String, tap: () -> Unit) {
        val next = "station.line.$line.next"
        val before = phone.frame(next)
        tap()
        val seen = mutableListOf<Rect>()
        phone.until("station $station") {
            phone.tagged(next).values.forEach(seen::add)
            phone.has(hasTestTag("station.$station"))
        }
        seen += phone.rest { phone.frame(next) }
        for (frame in seen) {
            assertEquals("$seen", before.top, frame.top, phone.density)
            assertEquals("$seen", before.left, frame.left, phone.density)
        }
    }

    @Test
    fun anEmptyDotOpensItsStationAndTheStripStaysInPlace() {
        open(KYOTO_LINE, KYOTO)
        phone.read("Start of line")
        reaches(1, KYOTO_LINE)
        phone.shoot("stepper-kyoto")
        staysInPlace(KYOTO_LINE, NISHIOJI) { phone.finger.tap(dot(NISHIOJI)) }
        reaches(2, KYOTO_LINE)
        assertTrue(phone.isSelected("station.stop.$NISHIOJI"))
        phone.read("Nishiōji Station")
        phone.gone("station.$KYOTO")
        phone.shoot("stepper-nishioji")
        staysInPlace(KYOTO_LINE, KYOTO) { phone.finger.tap(dot(KYOTO)) }
        phone.tap("screen.back")
        phone.see("home.search")
    }

    @Test
    fun arrowsMoveTheDotButOnlyAnEmptyDotLeavesTheStation() {
        open(KYOTO_LINE, KYOTO)
        phone.see("station.line.$KYOTO_LINE.previous").assertIsNotEnabled()
        repeat(7) { phone.tap("station.line.$KYOTO_LINE.next") }
        reaches(8, KYOTO_LINE)
        phone.see("station.line.$KYOTO_LINE.previous").assertIsEnabled()
        repeat(6) { phone.tap("station.line.$KYOTO_LINE.previous") }
        reaches(2, KYOTO_LINE)
        phone.rest { dot(NISHIOJI) }
        phone.finger.tap(dot(NISHIOJI))
        Thread.sleep(2_000)
        assertFalse(phone.has(hasTestTag("station.$NISHIOJI")))
        phone.see("station.$KYOTO")
        staysInPlace(KYOTO_LINE, KATSURAGAWA) { phone.finger.tap(dot(KATSURAGAWA)) }
        reaches(3, KYOTO_LINE)
    }

    @Test
    fun aLineOpensItsPageAndBackKeepsTheStationAndTheLineOpen() {
        open(KYOTO_LINE, KYOTO)
        val page = "station.line.$KYOTO_LINE.page"
        assertTrue(phone.words(page), "See all stations and map, JR Kyoto Line" in phone.words(page))
        phone.tap("station.line.$KYOTO_LINE.next")
        reaches(2, KYOTO_LINE)
        phone.tap(page)
        phone.see("line.$KYOTO_LINE")
        phone.see("line.trace")
        phone.tap("screen.back")
        phone.gone("line.$KYOTO_LINE")
        phone.see("station.$KYOTO")
        reaches(2, KYOTO_LINE)
    }

    @Test
    fun aDoubleTapOnADotMovesOneStation() {
        open(KYOTO_LINE, KYOTO)
        val place = dot(NISHIOJI)
        repeat(2) { phone.finger.tap(place) }
        phone.see("station.$NISHIOJI")
        Thread.sleep(2_000)
        assertFalse(phone.has(hasTestTag("station.$KATSURAGAWA")))
        reaches(2, KYOTO_LINE)
    }

    @Test
    fun theYamanoteLineGoesAroundAndStaysOpenWithAnotherLine() {
        open(YAMANOTE, YURAKUCHO)
        phone.reach("station.line.$KEIHIN_TOHOKU.toggle")
        phone.tap("station.line.$KEIHIN_TOHOKU.toggle")
        phone.see("station.line.$KEIHIN_TOHOKU.position")
        phone.reach("station.line.$YAMANOTE.position")
        phone.reach("station.line.$YAMANOTE.page")
        phone.rest { phone.frame("station.line.$YAMANOTE.next") }
        staysInPlace(YAMANOTE, TOKYO) {
            phone.compose.onAllNodes(hasTestTag("station.stop.$TOKYO")).onLast().performClick()
        }
        phone.until("stop 1 of 30") { position(YAMANOTE).startsWith("Stop 1 of 30") }
        phone.see("station.line.$KEIHIN_TOHOKU.position")
        phone.shoot("stepper-tokyo")
    }

    @Test
    fun theStripStaysInJapaneseWithLargeText() {
        phone.write(scale = 1.9f)
        open(KYOTO_LINE, KYOTO, language = "ja")
        staysInPlace(KYOTO_LINE, NISHIOJI) { phone.finger.tap(dot(NISHIOJI)) }
        phone.read("西大路駅")
        phone.shoot("stepper-large-text")
    }

    private companion object {
        const val KYOTO = "Q801046"
        const val NISHIOJI = "Q1071821"
        const val KATSURAGAWA = "Q1071814"
        const val YURAKUCHO = "Q801655"
        const val TOKYO = "Q283196"
        const val KYOTO_LINE = "Q1195820-jr-west"
        const val YAMANOTE = "Q693036-jr-east"
        const val KEIHIN_TOHOKU = "Q1197028-jr-east"
    }
}

package net.sakurabit.japanstationmap

import android.graphics.Bitmap
import android.graphics.Color
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.semantics.getOrNull
import androidx.compose.ui.test.hasContentDescription
import androidx.compose.ui.test.performClick
import androidx.test.ext.junit.runners.AndroidJUnit4
import kotlin.math.abs
import kotlin.math.max
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class MapFlowTest {
    @get:Rule
    val phone = Phone()

    private val free: ClosedFloatingPointRange<Float>
        get() = phone.frame("map.status").bottom + 20 * phone.density..phone.frame("map.sheet").top - 40 * phone.density

    private fun open(isCloser: Boolean = false) {
        phone.start()
        phone.see("map.sheet.name", seconds = 30)
        phone.see(KYOTO)
        phone.rest { phone.frame(KYOTO) }
        if (isCloser) pinch(60, 150)
    }

    private fun pinch(from: Int, to: Int, center: Offset = phone.frame(KYOTO).center) {
        phone.finger.pinch(center, from * phone.density, to * phone.density)
        phone.rest { phone.tagged("map.station.") }
    }

    private fun pin(): Pair<String, Rect> {
        var found: Pair<String, Rect>? = null
        phone.until("a pin in reach") {
            val room = free
            found = phone.rest { phone.tagged("map.place.") }.toList().firstOrNull { (_, frame) ->
                frame.top > room.start && frame.bottom < room.endInclusive && frame.left > 0 &&
                    frame.right < phone.picture().width
            }
            found != null
        }
        return checkNotNull(found)
    }

    private fun inView(prefix: String): Map<String, Rect> =
        phone.tagged(prefix).filterValues { phone.glass.contains(it.center) }

    private fun lonely(): Pair<String, Rect> {
        val room = free
        val marks = inView("map.").filterKeys { it != "map" && it != "map.sheet" }
        return inView("map.station.").toList().first { (tag, frame) ->
            frame.center.y in room && marks.none { (other, taken) -> other != tag && taken.overlaps(frame) }
        }
    }

    private fun kinds(): Set<String> = phone.tagged("map.place.").keys.mapNotNull {
        phone.see(it).fetchSemanticsNode().config.getOrNull(SemanticsProperties.StateDescription)
    }.toSet()

    private fun shown(): Int =
        Regex("\\d+").findAll(phone.words("map.status").replace(",", "")).maxOf { it.value.toInt() }

    private fun chosen(): List<String> = phone.tagged("map.station.").keys.filter(phone::isSelected)

    private fun checkCallout(pin: Rect) {
        val callout = phone.frame("map.callout")
        val gap = max(pin.top - callout.bottom, callout.top - pin.bottom) / phone.density
        assertTrue("callout $callout, pin $pin, gap $gap", gap in 0f..8f)
        assertTrue("callout $callout, pin $pin", pin.center.x in callout.left..callout.right)
    }

    @Test
    fun theMapIsDrawnInTheColoursOfTheLines() {
        open()
        val picture = phone.picture()
        assertTrue(count(picture, 0x00, 0x72, 0xBC) > 300)
    }

    @Test
    fun theChosenStationThePinsAndTheNamesAreDrawn() {
        open()
        val pins = phone.rest { inView("map.place.").filterValues { it.center.y in free } }
        val hub = phone.frame(KYOTO).center
        val dot = phone.frame(NISHIOJI).center
        val picture = phone.picture()
        val ink = share(picture, around(hub, 14)) { it.isNear(0x0B, 0x12, 0x20) }
        val name = share(picture, around(dot + Offset(0f, 30 * phone.density), 20, 8)) { it.isNear(0, 0, 0, 70) }
        assertTrue("ink of Kyoto $ink", ink > 0.3f)
        assertTrue("letters under Nishioji $name", name > 0.04f)
        assertTrue("no pin in view", pins.isNotEmpty())
        val warm = pins.mapValues { (_, frame) ->
            share(picture, around(frame.center, 16)) { Color.red(it) > 200 && Color.blue(it) < 100 }
        }
        assertTrue("colour of the pins $warm", warm.values.all { it > 0.1f })
    }

    private fun around(center: Offset, wide: Int, tall: Int = wide): Rect {
        val reach = Offset(wide * phone.density, tall * phone.density)
        return Rect(center - reach, center + reach)
    }

    private fun share(picture: Bitmap, frame: Rect, isWanted: (Int) -> Boolean): Float {
        val inside = frame.intersect(phone.glass)
        val pixels = IntArray(inside.width.toInt() * inside.height.toInt())
        val width = inside.width.toInt()
        picture.getPixels(pixels, 0, width, inside.left.toInt(), inside.top.toInt(), width, inside.height.toInt())
        return pixels.count(isWanted).toFloat() / pixels.size
    }

    private fun Int.isNear(red: Int, green: Int, blue: Int, reach: Int = 16) =
        abs(Color.red(this) - red) <= reach && abs(Color.green(this) - green) <= reach &&
            abs(Color.blue(this) - blue) <= reach

    private fun count(picture: Bitmap, red: Int, green: Int, blue: Int): Int {
        val pixels = IntArray(picture.width * picture.height)
        picture.getPixels(pixels, 0, picture.width, 0, 0, picture.width, picture.height)
        return pixels.count { it.isNear(red, green, blue, 12) }
    }

    @Test
    fun aPinShowsItsCalloutWhichFollowsTheMapAndOpensThePlace() {
        open(isCloser = true)
        val (tag, before) = pin()
        val name = phone.words(tag)
        phone.finger.tap(before.center)
        phone.see("map.callout")
        Thread.sleep(2_000)
        checkCallout(phone.frame(tag))
        phone.shoot("map-callout")
        val room = free
        phone.finger.drag(Offset(30 * phone.density, room.start), Offset(0f, 40 * phone.density))
        val after = phone.rest { phone.frame(tag) }
        assertTrue("$name moved from $before to $after", after.top - before.top > 10 * phone.density)
        checkCallout(after)
        phone.finger.tap(phone.frame("map.callout").center)
        phone.see(tag.replace("map.place.", "place."))
        phone.tap("screen.back")
        phone.see("map.layer.history")
    }

    @Test
    fun theChipsShowAndHideEachLayer() {
        val history = setOf("Temple", "Shrine", "Castle", "Garden")
        open(isCloser = true)
        pin()
        phone.tap("map.layer.sights")
        phone.until("history alone") { kinds().let { it.isNotEmpty() && history.containsAll(it) } }
        phone.shoot("map-history")
        phone.tap("map.layer.history")
        phone.until("stations alone") { kinds().isEmpty() }
        phone.tap("map.layer.sights")
        phone.until("sights alone") { kinds().let { it.isNotEmpty() && it.none(history::contains) } }
    }

    @Test
    fun aTapSelectsAStationAndTheMapStaysStill() {
        open()
        val kyoto = phone.frame(KYOTO)
        val (other, frame) = lonely()
        val name = phone.words(other)
        phone.finger.tap(frame.center)
        phone.until("$name in the sheet") { phone.words("map.sheet.name") == name }
        assertEquals(listOf(other), chosen())
        val after = phone.rest { phone.frame(KYOTO) }
        assertTrue(
            "the map moved from $kyoto to $after",
            (after.center - kyoto.center).getDistance() < 2 * phone.density
        )
        phone.shoot("map-other-station")
        phone.finger.tap(after.center)
        phone.until("Kyoto again") { chosen() == listOf(KYOTO) }
    }

    @Test
    fun draggingAndPinchingFromAStationMoveTheMapAndKeepTheChoice() {
        open()
        val before = phone.frame(KYOTO)
        phone.finger.drag(before.center, Offset(40f, 40f) * phone.density)
        val after = phone.rest { phone.frame(KYOTO) }
        assertTrue("from $before to $after", after.center.x - before.center.x > 10 * phone.density)
        assertEquals(listOf(KYOTO), chosen())
        val apart = after.center.x - phone.frame(NISHIOJI).center.x
        pinch(80, 130)
        val wider = phone.frame(KYOTO).center.x - phone.frame(NISHIOJI).center.x
        assertTrue("from $apart to $wider", wider > apart * 1.1f)
        assertEquals(listOf(KYOTO), chosen())
    }

    @Test
    fun farOutTheStationsKeepTheirDistanceAndTheMapStillMoves() {
        open()
        val near = shown()
        pinch(220, 50)
        phone.until("more than ${near * 2} stations") { shown() > near * 2 }
        val pins = phone.rest { inView("map.station.") }
        phone.shoot("map-far")
        assertTrue(pins.size > 5)
        val places = pins.values.map { it.center }
        for ((index, place) in places.withIndex()) {
            for (other in places.drop(index + 1)) {
                assertTrue("$place and $other", (place - other).getDistance() > 20 * phone.density)
            }
        }
        val room = free
        val (tag, frame) = pins.toList().first { (_, it) ->
            it.center.y in room && it.center.x in 80 * phone.density..280 * phone.density
        }
        phone.finger.tap(frame.center)
        phone.until("$tag is chosen") { phone.isSelected(tag) }
        val start = phone.rest { phone.frame(tag) }
        phone.finger.drag(start.center, Offset(80 * phone.density, 0f))
        val end = phone.rest { phone.frame(tag) }
        assertTrue("from $start to $end", end.center.x - start.center.x > 30 * phone.density)
        assertTrue(phone.isSelected(tag))
    }

    @Test
    fun kyotoSaysTheShinkansenStopsThereAndItsLineMoves() {
        open()
        val kyoto = phone.see(KYOTO).fetchSemanticsNode()
        assertEquals("Shinkansen stop", kyoto.config.getOrNull(SemanticsProperties.StateDescription))
        val frame = kyoto.boundsInWindow
        val left = (frame.right + 30 * phone.density).toInt()
        val film = List(6) {
            Thread.sleep(150)
            val whole = phone.picture()
            Bitmap.createBitmap(whole, left, frame.top.toInt(), whole.width - left, (100 * phone.density).toInt())
        }
        val changes = film.zipWithNext(::changed)
        assertTrue("nothing moves beside $frame: $changes", changes.max() > 200)
    }

    private fun changed(before: Bitmap, after: Bitmap): Int {
        val old = IntArray(before.width * before.height)
        val new = IntArray(old.size)
        before.getPixels(old, 0, before.width, 0, 0, before.width, before.height)
        after.getPixels(new, 0, after.width, 0, 0, after.width, after.height)
        return old.indices.count { abs(Color.red(old[it]) - Color.red(new[it])) > 24 }
    }

    @Test
    fun theSheetComesBackAfterSearch() {
        open()
        phone.tap("home.search")
        phone.see("search.field")
        phone.see(hasContentDescription("Back")).performClick()
        phone.gone("search.field")
        phone.see("map.sheet.name")
    }

    private companion object {
        const val KYOTO = "map.station.Q801046"
        const val NISHIOJI = "map.station.Q1071821"
    }
}

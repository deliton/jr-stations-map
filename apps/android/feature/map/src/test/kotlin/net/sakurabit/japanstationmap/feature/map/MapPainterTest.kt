package net.sakurabit.japanstationmap.feature.map

import android.graphics.Bitmap
import androidx.compose.animation.core.tween
import androidx.compose.runtime.BroadcastFrameClock
import com.google.gson.JsonParser
import java.io.File
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.flowOf
import kotlinx.coroutines.launch
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest
import kotlinx.coroutines.withContext
import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.LineDetail
import net.sakurabit.japanstationmap.core.data.StationArea
import net.sakurabit.japanstationmap.core.data.StationRecord
import net.sakurabit.japanstationmap.core.design.TagSide
import net.sakurabit.japanstationmap.core.location.UserFix
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.maplibre.android.style.layers.PropertyValue
import org.maplibre.geojson.FeatureCollection
import org.maplibre.geojson.LineString
import org.maplibre.geojson.Point
import org.maplibre.geojson.Polygon

@OptIn(ExperimentalCoroutinesApi::class)
class MapPainterTest {
    private class NotedPaper : MapPaper {
        val drawn = mutableMapOf<String, FeatureCollection>()
        val looks = mutableMapOf<String, Map<String, Any?>>()
        val rooms = mutableSetOf<String>()

        override fun draw(source: String, features: FeatureCollection) {
            drawn[source] = features
        }

        override fun look(layer: String, vararg values: PropertyValue<*>) {
            looks[layer] = values.associate { it.name to it.value }
        }

        override fun stamp(name: String, picture: Bitmap) = Unit

        override fun keepRoom(room: RoomSize) {
            rooms += room.key
        }

        fun features(source: String) = drawn.getValue(source).features().orEmpty()
    }

    private val paper = NotedPaper()
    private val painter = MapPainter(paper)
    private val stop = StationRecord("a", "京都駅", MapFixtures.kyotoCentre, lineCount = 3, isShinkansenStop = true)
    private val halt = StationRecord("b", "西大路駅", Coordinate(34.98, 135.73), listOf("0072BC"), lineCount = 1)
    private val marks =
        MapMarks(listOf(stop, halt), MapFixtures.hub(id = "b"), mapOf("a" to TagSide.Left, "b" to TagSide.Right), 20.0)

    @Test
    fun everyLayerAndSourceItPaintsIsInTheStyle() = runTest {
        val style = JsonParser.parseString(File("src/main/assets", MapStyle.ASSET).readText()).asJsonObject
        painter.weigh(LineWeight.opening)
        painter.lines(LineFeatures.of(emptyList(), emptyList()))
        painter.links(emptyList())
        painter.stations(marks)
        painter.places(marks, null)
        painter.person(null)
        for (source in HubSource.entries) {
            painter.hub(null, source)
            painter.grow(source, 1.0, 1.0)
        }
        val layers = style["layers"].asJsonArray.map { it.asJsonObject["id"].asString }
        assertTrue(layers.containsAll(paper.looks.keys))
        assertEquals(style["sources"].asJsonObject.keySet() - "base", paper.drawn.keys)
    }

    @Test
    fun linesKeepTheirOrderColorAndKind() = runTest {
        val area = StationArea(MapFixtures.region(0.1))
        val paths = MapFixtures.database.linePaths(LineDetail.Near, area, emptyMap())
        val lines = paths.map { LinePaint.shaded(it, LineDetail.Near) }
        painter.lines(LineFeatures.of(lines, ExpressPath.unshared(paths)))
        assertEquals(paths.size, paper.features("tracks").size)
        val shades = paper.features("shades")
        assertEquals(lines.sumOf { it.pieces.size }, shades.size)
        assertEquals(lines.indices.toSet(), shades.map { it.getNumberProperty("order").toInt() }.toSet())
        assertTrue(shades.all { it.getStringProperty("color").matches(Regex("#[0-9a-f]{6}")) })
        assertTrue(paper.features("tracks").any { it.getBooleanProperty("express") })
        assertTrue(paper.features("glow").all { it.geometry() is LineString })
    }

    @Test
    fun theDotKeepsItsWholeSizeWithTheRing() {
        painter.weigh(LineWeight(8.0))
        val dot = paper.looks.getValue("station")
        val whole = 2 * ((dot["circle-radius"] as Float) + (dot["circle-stroke-width"] as Float))
        assertNear(LineWeight(8.0).dot, whole.toDouble())
        assertEquals(12f, paper.looks.getValue("casing")["line-width"])
        assertEquals(1f, paper.looks.getValue("casing")["line-opacity"])
        painter.weigh(LineWeight(LineWeight.THINNEST))
        assertEquals(0f, paper.looks.getValue("casing")["line-opacity"])
    }

    @Test
    fun theSelectedStationLeavesItsDotNameAndTagToTheHub() {
        painter.stations(marks)
        val (first, second) = paper.features("stations")
        assertEquals("京都駅", first.getStringProperty("title"))
        assertEquals("#0B1220", first.getStringProperty("color"))
        assertEquals(false, first.getBooleanProperty("isHub"))
        assertEquals("#0072bc", second.getStringProperty("color"))
        assertEquals(true, second.getBooleanProperty("isHub"))
        assertEquals(TagStamp(20.0, TagSide.Left).key, paper.features("tags").single().getStringProperty("stamp"))
    }

    @Test
    fun everyMarkKeepsNamesOutOfItsOwnRoom() {
        val pin = MapFixtures.place("c", "shrine", MapFixtures.kyotoCentre)
        painter.stations(marks.copy(places = listOf(pin), user = MapFixtures.kyotoCentre))
        val rooms = paper.features("stations").filter { it.hasProperty("room") }
        assertEquals(
            listOf("room 48 44" to "center", "room 58 ${HubBox.HEIGHT.toInt()}" to "center") +
                listOf("room 48 46" to "bottom", "room 24 20" to "center"),
            rooms.map { it.getStringProperty("room") to it.getStringProperty("anchor") }
        )
        assertEquals(rooms.map { it.getStringProperty("room") }.toSet(), paper.rooms)
        assertTrue(rooms.none { it.hasProperty("title") || it.hasProperty("isHub") })
    }

    @Test
    fun aStationOnlyOfTheShinkansenHasAPaleRing() {
        val station = StationRecord("c", "", MapFixtures.kyotoCentre, listOf("0B1220"), 1, isShinkansenStop = true)
        assertEquals("#9CC4FF", MapFeatures.pinColor(station))
    }

    @Test
    fun anExactPositionIsADotAndARoughOneACircle() {
        painter.person(UserFix(MapFixtures.kyotoCentre, 20.0))
        assertTrue(paper.features("user").single().geometry() is Point)
        assertTrue(paper.features("reach").isEmpty())
        painter.person(UserFix(MapFixtures.kyotoCentre, 2000.0))
        assertTrue(paper.features("user").isEmpty())
        val ring = (paper.features("reach").single().geometry() as Polygon).coordinates().single()
        assertEquals(ring.first(), ring.last())
        for (corner in ring) {
            val away = Coordinate(corner.latitude(), corner.longitude()).meters(MapFixtures.kyotoCentre)
            assertEquals(2000.0, away, 20.0)
        }
    }

    @Test
    fun aNewHubGrowsWhileTheOldOneShrinks() = runTest {
        val clock = BroadcastFrameClock()
        val first = HubStamp(MapFixtures.hub(id = "a"), labelIsAbove = false, tag = null)
        val second = HubStamp(MapFixtures.hub(id = "b"), labelIsAbove = false, tag = null)
        val stage = HubStage(painter) {}
        stage.run(flowOf(first), spring = null)
        assertEquals(1f, size("hub"))
        val job = launch { withContext(clock) { stage.run(flowOf(second), tween(100)) } }
        runCurrent()
        clock.sendFrame(0)
        runCurrent()
        clock.sendFrame(50_000_000)
        runCurrent()
        assertEquals(second.key, paper.features("hub").single().getStringProperty("stamp"))
        assertEquals(first.key, paper.features("hub-leaving").single().getStringProperty("stamp"))
        assertTrue(size("hub") > 0.4f && size("hub") < 1f)
        assertTrue(size("hub-leaving") > 0.4f && size("hub-leaving") < 1f)
        clock.sendFrame(100_000_000)
        runCurrent()
        job.join()
        assertEquals(1f, size("hub"))
        assertTrue(paper.features("hub-leaving").isEmpty())
    }

    @Test
    fun aMovedNameDoesNotMakeTheHubGrowAgain() = runTest {
        val stage = HubStage(painter) {}
        val below = HubStamp(MapFixtures.hub(), labelIsAbove = false, tag = null)
        stage.run(flowOf(below), spring = null)
        paper.drawn.remove("hub-leaving")
        stage.run(flowOf(below.copy(labelIsAbove = true)), spring = null)
        assertTrue("hub-leaving" !in paper.drawn)
        assertEquals(below.copy(labelIsAbove = true).key, paper.features("hub").single().getStringProperty("stamp"))
    }

    private fun size(layer: String): Float = paper.looks.getValue(layer)["icon-size"] as Float
}

package net.sakurabit.japanstationmap.feature.map

import com.google.gson.JsonArray
import com.google.gson.JsonObject
import com.google.gson.JsonParser
import java.io.File
import kotlinx.coroutines.test.runTest
import net.sakurabit.japanstationmap.core.data.StationLanguage
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class MapStyleTest {
    private val assets = File("src/main/assets")
    private val template = File(assets, MapStyle.ASSET).readText()

    @Test
    fun everyColorAndNameIsFilledIn() {
        for (isDark in listOf(false, true)) {
            for (isJapanese in listOf(false, true)) {
                val style = MapStyle.json(template, isDark, isJapanese)
                assertFalse(style.contains("\"@"))
                assertTrue(JsonParser.parseString(style).isJsonObject)
            }
        }
    }

    @Test
    fun namesFollowTheLanguageOfTheApp() {
        assertEquals(listOf("name:ja", "name"), names(isJapanese = true))
        assertEquals(listOf("name:en", "name:latin", "name"), names(isJapanese = false))
    }

    @Test
    fun theMapShowsNoPlacesOfInterest() {
        val tables = layers().mapNotNull { it["source-layer"]?.asString }.toSet()
        assertFalse("poi" in tables)
        assertTrue(tables.containsAll(listOf("water", "transportation", "place")))
    }

    @Test
    fun everyFontHasItsLatinAndKanaGlyphs() {
        val fonts = layers().mapNotNull { it["layout"]?.asJsonObject?.get("text-font")?.asJsonArray }
        assertFalse(fonts.isEmpty())
        for (font in fonts.map { it.single().asString }.toSet()) {
            val letters = File(assets, "map/fonts/$font").listFiles().orEmpty().flatMap { GlyphFile.letters(it) }
            val wanted = "Kyōto Station's 50 – がぎぐゃっゟ さいたま ヴァッセ ヶ ー ・ （）"
            assertEquals(font, emptyList<Char>(), wanted.filterNot { it.code in letters }.toList())
        }
    }

    @Test
    fun theStationsStandOverTheLinesAndTheLinesOverTheNames() {
        val order = layers().map { it["id"].asString }
        val wanted = listOf("land", "road-main", "glow-0", "casing", "casing-express", "city", "line", "line-express")
        val marks = listOf("link-edge", "link-core", "station", "place", "tag", "hub-leaving", "hub", "user")
        assertEquals(wanted + marks, order.filter { it in wanted + marks })
    }

    @Test
    fun theGroundAloneKeepsTheMapAndDropsTheRailway() {
        val full = MapStyle.json(template, isDark = false, isJapanese = true)
        val ground = JsonParser.parseString(MapStyle.ground(full)).asJsonObject
        val kept = ground["layers"].asJsonArray.map { it.asJsonObject["id"].asString }
        assertEquals(setOf("base"), ground["sources"].asJsonObject.keySet())
        assertTrue(kept.containsAll(listOf("land", "water", "road-main", "city")))
        assertTrue(kept.none { it in listOf("line", "casing", "station", "hub", "user", "glow-0") })
        assertEquals(kept, layers().map { it["id"].asString }.filter { it in kept })
    }

    @Test
    fun aStationNameGivesWayToTheRoomOfEveryMark() {
        val byName = layers().associateBy { it["id"].asString }
        val name = byName.getValue("station-name")
        val room = byName.getValue("room")
        assertEquals("room", layers().last()["id"].asString)
        assertEquals(name["source"], room["source"])
        val layout = room["layout"].asJsonObject
        assertTrue(layout["icon-allow-overlap"].asBoolean)
        assertFalse(layout.has("icon-ignore-placement"))
        assertFalse(name["layout"].asJsonObject.has("text-allow-overlap"))
    }

    @Test
    fun aStationNameStaysOnOneLine() = runTest {
        val layout = layers().first { it["id"].asString == "station-name" }["layout"].asJsonObject
        val longest = MapFixtures.database.stations(StationLanguage.English).maxOf { it.title.length }
        assertTrue(layout["text-max-width"].asInt > longest)
    }

    @Test
    fun aNameStartsUnderTheRoomOfItsOwnStation() {
        val layout = layers().first { it["id"].asString == "station-name" }["layout"].asJsonObject
        val start = layout["text-offset"].asJsonArray[1].asDouble * layout["text-size"].asDouble
        assertTrue(start - layout["text-padding"].asDouble > RoomSize.station.height / 2.0)
    }

    @Test
    fun theLightAroundTheExpressLinesEndsFlat() {
        for (layer in layers().filter { it["id"].asString.startsWith("glow") }) {
            assertEquals("butt", layer["layout"].asJsonObject["line-cap"].asString)
        }
    }

    private fun names(isJapanese: Boolean): List<String> {
        val city = layers(isJapanese).first { it["id"].asString == "city" }
        val field: JsonArray = city["layout"].asJsonObject["text-field"].asJsonArray
        assertEquals("coalesce", field[0].asString)
        return field.drop(1).map { it.asJsonArray[1].asString }
    }

    private fun layers(isJapanese: Boolean = true): List<JsonObject> = JsonParser
        .parseString(MapStyle.json(template, isDark = false, isJapanese))
        .asJsonObject["layers"]
        .asJsonArray
        .map { it.asJsonObject }
}

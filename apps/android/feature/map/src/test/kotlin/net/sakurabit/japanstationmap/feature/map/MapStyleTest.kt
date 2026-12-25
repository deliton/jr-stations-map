package net.sakurabit.japanstationmap.feature.map

import com.google.gson.JsonArray
import com.google.gson.JsonObject
import com.google.gson.JsonParser
import java.io.File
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
            for (range in listOf("0-255", "256-511", "8192-8447", "12288-12543", "65280-65535")) {
                assertTrue("$font $range", File(assets, "map/fonts/$font/$range.pbf").length() > 1000)
            }
        }
    }

    @Test
    fun theStationsStandOverTheLinesAndTheLinesOverTheNames() {
        val order = layers().map { it["id"].asString }
        val wanted = listOf("land", "road-main", "glow-0", "casing", "casing-express", "city", "line", "line-express")
        val marks = listOf("link-edge", "link-core", "station", "place", "tag", "hub-leaving", "hub", "user")
        assertEquals(wanted + marks, order.filter { it in wanted + marks })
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

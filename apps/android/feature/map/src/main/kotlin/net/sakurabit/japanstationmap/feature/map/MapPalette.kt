package net.sakurabit.japanstationmap.feature.map

import android.content.Context
import androidx.core.graphics.toColorInt
import com.google.gson.JsonArray
import com.google.gson.JsonParser
import net.sakurabit.japanstationmap.core.design.JRColor

object MapPalette {
    private val light =
        mapOf(
            "landFar" to "#E6F2D8",
            "land" to "#FAFAF2",
            "green" to "#E2EED6",
            "sand" to "#F6F3E4",
            "waterFar" to "#6EC2F2",
            "water" to "#BAE5F9",
            "building" to "#F1F1EA",
            "road" to "#DEDED8",
            "roadSmall" to "#EEEEE8",
            "border" to "#C9C6BF",
            "roadName" to "#A8A8A8",
            "waterName" to "#5FA3C9",
            "district" to "#9A9A98",
            "city" to "#8F8F8F",
            "stationName" to "#1C1C1E",
            "stationHalo" to "#FFFFFF"
        )

    private val dark =
        mapOf(
            "landFar" to "#2A3329",
            "land" to "#2B2D31",
            "green" to "#2C3731",
            "sand" to "#35342F",
            "waterFar" to "#1A3A56",
            "water" to "#1D3B50",
            "building" to "#313338",
            "road" to "#45484D",
            "roadSmall" to "#383A3F",
            "border" to "#5A5D63",
            "roadName" to "#85878C",
            "waterName" to "#5E8CA8",
            "district" to "#8F9196",
            "city" to "#9EA0A5",
            "stationName" to "#F2F2F7",
            "stationHalo" to "#1C1C1E"
        )

    private val shared =
        mapOf(
            "glow" to JRColor.ShinkansenGlow,
            "casing" to JRColor.LineCasing,
            "accent" to JRColor.Accent
        )

    fun colors(isDark: Boolean): Map<String, String> =
        (if (isDark) dark else light) + shared.mapValues { (_, color) -> css(color.argb(isDark)) }

    fun land(isDark: Boolean): Int = colors(isDark).getValue("land").toColorInt()

    fun css(argb: Int): String = "#%06X".format(argb and 0xFFFFFF)
}

object MapStyle {
    const val ASSET = "map/style.json"
    private const val BASE = "base"
    private const val EMPTY = """{"type":"FeatureCollection","features":[]}"""
    private val japanese = listOf("name:ja", "name")
    private val english = listOf("name:en", "name:latin", "name")

    fun read(context: Context, isDark: Boolean, isJapanese: Boolean): String =
        json(context.assets.open(ASSET).bufferedReader().use { it.readText() }, isDark, isJapanese)

    fun json(template: String, isDark: Boolean, isJapanese: Boolean): String {
        val names = (if (isJapanese) japanese else english).joinToString(",") { """["get","$it"]""" }
        val filled = template.replace("\"@name\"", """["coalesce",$names]""").replace("\"@empty\"", EMPTY)
        return MapPalette.colors(isDark).entries.fold(filled) { style, (name, color) ->
            style.replace("\"@$name\"", "\"$color\"")
        }
    }

    fun ground(json: String): String {
        val style = JsonParser.parseString(json).asJsonObject
        val layers = style.getAsJsonArray("layers").filter { it.asJsonObject["source"]?.asString in listOf(null, BASE) }
        val sources = style.getAsJsonObject("sources")
        for (name in sources.keySet().filter { it != BASE }) sources.remove(name)
        style.add("layers", JsonArray().apply { layers.forEach(::add) })
        return style.toString()
    }
}

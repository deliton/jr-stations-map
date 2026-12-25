package net.sakurabit.japanstationmap.core.design

import java.io.File
import org.json.JSONObject

object IosFiles {
    private val repository = File(checkNotNull(System.getProperty("jr.repository")))
    private val app =
        listOf("apps/ios/JRStationsMap", "JRStationsMap")
            .map { File(repository, it) }
            .first { File(it, "Assets.xcassets").isDirectory }

    val database = File(checkNotNull(System.getProperty("jr.database")))

    fun strings(): JSONObject =
        JSONObject(File(app, "Localization/Localizable.xcstrings").readText()).getJSONObject("strings")

    fun colorSets(): Map<String, List<Long>> = File(app, "Assets.xcassets/Colors")
        .listFiles { file -> file.extension == "colorset" }
        .orEmpty()
        .associate { it.nameWithoutExtension to colors(File(it, "Contents.json")) }

    private fun colors(file: File): List<Long> {
        val entries = JSONObject(file.readText()).getJSONArray("colors")
        return (0 until entries.length())
            .map { entries.getJSONObject(it) }
            .sortedBy { it.has("appearances") }
            .map { argb(it.getJSONObject("color").getJSONObject("components")) }
    }

    private fun argb(components: JSONObject): Long {
        val alpha = Math.round(components.getString("alpha").toDouble() * 255)
        return listOf("red", "green", "blue").fold(alpha) { sum, name ->
            sum * 256 + java.lang.Long.decode(components.getString(name))
        }
    }
}

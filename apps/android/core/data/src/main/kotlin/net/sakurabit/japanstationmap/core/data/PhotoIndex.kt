package net.sakurabit.japanstationmap.core.data

import java.io.File
import java.io.IOException
import kotlinx.serialization.SerializationException
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.boolean
import kotlinx.serialization.json.buildJsonObject
import kotlinx.serialization.json.int
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive
import kotlinx.serialization.json.long
import kotlinx.serialization.json.put

internal object PhotoIndex {
    const val NAME = "index.json"

    fun read(file: File): Map<String, PhotoCacheEntry> =
        try {
            Json.parseToJsonElement(file.readText()).jsonObject.mapValues { (_, value) -> entry(value.jsonObject) }
        } catch (_: IOException) {
            emptyMap()
        } catch (_: SerializationException) {
            emptyMap()
        } catch (_: IllegalArgumentException) {
            emptyMap()
        } catch (_: NoSuchElementException) {
            emptyMap()
        }

    fun text(entries: Map<String, PhotoCacheEntry>): String =
        JsonObject(entries.mapValues { json(it.value) }).toString()

    private fun entry(json: JsonObject): PhotoCacheEntry = PhotoCacheEntry(
        downloads = json.getValue("downloads").jsonPrimitive.int,
        savedAt = json["savedAt"]?.jsonPrimitive?.long,
        lastUsed = json.getValue("lastUsed").jsonPrimitive.long,
        bytes = json.getValue("bytes").jsonPrimitive.int,
        isPermanent = json.getValue("isPermanent").jsonPrimitive.boolean,
    )

    private fun json(entry: PhotoCacheEntry): JsonObject = buildJsonObject {
        put("downloads", entry.downloads)
        entry.savedAt?.let { put("savedAt", it) }
        put("lastUsed", entry.lastUsed)
        put("bytes", entry.bytes)
        put("isPermanent", entry.isPermanent)
    }
}

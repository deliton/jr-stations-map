package net.sakurabit.japanstationmap.core.data

import java.text.Normalizer
import java.util.Locale
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.serialization.SerializationException
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.jsonArray
import kotlinx.serialization.json.jsonPrimitive

class RecentSearchStore(private val storage: SettingsStorage) {
    private val current = MutableStateFlow(read(storage.text(KEY)))

    val items: StateFlow<List<String>> = current.asStateFlow()

    fun add(text: String) {
        val trimmed = SearchQuery.trimmed(text)
        if (trimmed.isEmpty()) return
        val others = current.value.filter { folded(it) != folded(trimmed) }
        val items = (listOf(trimmed) + others).take(LIMIT)
        current.value = items
        storage.setText(KEY, JsonArray(items.map(::JsonPrimitive)).toString())
    }

    companion object {
        const val KEY = "search.recent"
        const val LIMIT = 5
        private const val FIRST_WITH_OWN_MARKS = '\u0510'
        private val marks = Regex("\\p{M}+")

        fun folded(text: String): String =
            Normalizer.normalize(text, Normalizer.Form.NFC).map(::folded).joinToString("")

        private fun folded(character: Char): String {
            val text = character.toString()
            val base = if (character >= FIRST_WITH_OWN_MARKS) text else plain(text)
            return base.lowercase(Locale.ROOT)
        }

        private fun plain(text: String): String = Normalizer.normalize(text, Normalizer.Form.NFD).replace(marks, "")

        private fun read(text: String?): List<String> =
            try {
                Json.parseToJsonElement(text ?: "[]").jsonArray.map { it.jsonPrimitive.content }
            } catch (_: SerializationException) {
                emptyList()
            }
    }
}

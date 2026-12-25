package net.sakurabit.japanstationmap.core.design

import android.content.Context
import android.content.res.Configuration
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import java.util.Locale
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.annotation.Config

@RunWith(AndroidJUnit4::class)
@Config(sdk = [36])
class StringsTest {
    private val catalog = IosFiles.strings()
    private val english = context(Locale.US)
    private val japanese = context(Locale.JAPAN)
    private val androidOnly =
        setOf("design_language", "design_expanded", "design_collapsed", "design_credit_base_map")

    private fun context(locale: Locale): Context {
        val app = ApplicationProvider.getApplicationContext<Context>()
        val configuration = Configuration(app.resources.configuration).apply { setLocale(locale) }
        return app.createConfigurationContext(configuration)
    }

    private fun plain(text: String): String = text.replace(Regex("%(\\d+\\$)?(,d|lld|s|@|#@\\w+@)"), "%")

    private fun texts(language: String, entry: JSONObject): List<String> {
        val local = entry.optJSONObject("localizations")?.optJSONObject(language) ?: return emptyList()
        return values(local)
    }

    private fun values(node: JSONObject): List<String> = node.keys().asSequence().toList().flatMap { key ->
        val child = node.get(key)
        if (key == "value") listOf(plain(child.toString())) else (child as? JSONObject)?.let(::values).orEmpty()
    }

    private fun entries(): Sequence<JSONObject> = catalog.keys().asSequence().map { catalog.getJSONObject(it) }

    @Test
    fun everyTextIsInTheIosCatalogWordForWord() {
        val names = R.string::class.java.fields.map { it.name }.filter { it.startsWith("design_") } - androidOnly
        assertTrue(names.size > 60)
        for (name in names) {
            val id = R.string::class.java.getField(name).getInt(null)
            val pair = plain(japanese.getString(id)) to plain(english.getString(id))
            assertTrue("$name $pair", entries().any { pair.first in texts("ja", it) && pair.second in texts("en", it) })
        }
    }

    @Test
    fun countsArePluralInEnglish() {
        val terms = R.plurals.design_glossary_terms
        assertEquals("1 term", english.resources.getQuantityString(terms, 1, 1))
        assertEquals("6 terms", english.resources.getQuantityString(terms, 6, 6))
        assertEquals("6語", japanese.resources.getQuantityString(terms, 6, 6))
        val stops = R.plurals.design_distance_stops
        assertEquals("1 stop", english.resources.getQuantityString(stops, 1, 1))
        assertEquals("2 stops", english.resources.getQuantityString(stops, 2, 2))
        val results = R.plurals.design_search_summary
        assertEquals("1 result for “Kyo”", english.resources.getQuantityString(results, 1, "Kyo", 1))
        assertEquals("「Kyo」の検索結果 4件", japanese.resources.getQuantityString(results, 4, "Kyo", 4))
    }

    @Test
    fun aPhoneInAnotherLanguageGetsEnglish() {
        assertEquals("Credits", context(Locale.forLanguageTag("pt-BR")).getString(R.string.design_credits))
        assertEquals("出典", japanese.getString(R.string.design_credits))
    }
}

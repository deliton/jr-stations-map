package net.sakurabit.japanstationmap.core.data

import java.util.Locale

enum class StationLanguage(val tag: String) {
    Japanese("ja"),
    English("en"),
    ;

    companion object {
        fun preferred(languages: List<String>): StationLanguage {
            val supported = languages.firstOrNull { tag -> entries.any { tag.startsWith(it.tag) } }
            return if (supported?.startsWith(Japanese.tag) == true) Japanese else English
        }
    }
}

object AppLanguage {
    fun locale(languages: List<Locale>): Locale = Locale.Builder()
        .setLanguage(StationLanguage.preferred(languages.map { it.toLanguageTag() }).tag)
        .setRegion(languages.firstOrNull()?.country.orEmpty())
        .build()
}

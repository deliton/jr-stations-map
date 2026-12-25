package net.sakurabit.japanstationmap.core.data

import java.util.Locale

data class LocalizedText(val japanese: String, val english: String) {
    fun resolved(isJapanese: Boolean): String = if (isJapanese) japanese else english

    fun resolved(locale: Locale): String = resolved(isJapanese(locale))

    fun counterpart(isJapanese: Boolean): String = resolved(!isJapanese)

    fun counterpart(locale: Locale): String = counterpart(isJapanese(locale))

    val withoutStation: LocalizedText
        get() = LocalizedText(trimmed(japanese, "駅"), trimmed(english, " Station"))

    companion object {
        fun isJapanese(locale: Locale): Boolean = locale.language == Locale.JAPANESE.language

        fun of(japanese: String, translation: String?): LocalizedText =
            LocalizedText(japanese, translation?.ifEmpty { null } ?: japanese)

        fun either(japanese: String?, english: String?): LocalizedText? {
            val translation = english?.ifEmpty { null }
            val base = japanese?.ifEmpty { null } ?: translation ?: return null
            return LocalizedText(base, translation ?: base)
        }

        private fun trimmed(text: String, suffix: String): String =
            if (text.length > suffix.length) text.removeSuffix(suffix) else text
    }
}

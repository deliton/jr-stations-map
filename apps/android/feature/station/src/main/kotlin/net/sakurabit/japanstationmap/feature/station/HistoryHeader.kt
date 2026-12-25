package net.sakurabit.japanstationmap.feature.station

import net.sakurabit.japanstationmap.core.data.LocalizedText
import net.sakurabit.japanstationmap.core.data.StationDetail
import net.sakurabit.japanstationmap.core.data.StationStory

data class HistoryHeader(val kicker: LocalizedText, val title: LocalizedText, val intro: LocalizedText) {
    companion object {
        fun of(story: StationStory?, detail: StationDetail): HistoryHeader = HistoryHeader(
            kicker = kicker(story?.title, detail),
            title = eachLanguage(story?.title, detail.summary.name),
            intro = LocalizedText(
                japanese = story?.intro?.japanese ?: detail.about?.japanese ?: "",
                english = story?.intro?.translation ?: detail.about?.translation ?: "",
            ),
        )

        fun around(station: LocalizedText): LocalizedText =
            LocalizedText(japanese = station.japanese + "周辺", english = "Around " + station.english)

        private fun kicker(title: LocalizedText?, detail: StationDetail): LocalizedText {
            val place = StationFacts.eyebrow(detail)
            val around = around(detail.summary.name)
            return LocalizedText(
                japanese = if (title == null) place.japanese else around.japanese,
                english = if (title?.isTranslated == true) around.english else place.english,
            )
        }

        private fun eachLanguage(text: LocalizedText?, fallback: LocalizedText) = LocalizedText(
            japanese = text?.japanese ?: fallback.japanese,
            english = text?.translation ?: fallback.english,
        )
    }
}

val LocalizedText.isTranslated: Boolean get() = japanese != english

val LocalizedText.translation: String? get() = english.takeIf { isTranslated }

fun LocalizedText.isWritten(isJapanese: Boolean): Boolean = isJapanese || isTranslated

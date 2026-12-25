package net.sakurabit.japanstationmap.core.data

data class HistoryEvent(val year: Int, val text: LocalizedText, val sourceId: String)

data class GlossaryEntry(val term: LocalizedText, val reading: String?, val explanation: LocalizedText)

data class TextSource(
    val id: String,
    val title: String,
    val url: String?,
    val historyUrl: String?,
    val license: String,
    val licenseUrl: String?,
    val notice: LocalizedText,
)

data class TownHighlight(val title: LocalizedText? = null, val text: LocalizedText, val sourceId: String)

data class TownHistory(
    val id: String,
    val name: LocalizedText,
    val events: List<HistoryEvent>,
    val highlights: List<TownHighlight>,
    val sources: List<TextSource>,
)

data class StationStory(val title: LocalizedText?, val intro: LocalizedText?, val today: LocalizedText?) {
    companion object {
        fun of(title: LocalizedText?, intro: LocalizedText?, today: LocalizedText?): StationStory? =
            if (title == null && intro == null && today == null) null else StationStory(title, intro, today)
    }
}

data class StationHistory(
    val events: List<HistoryEvent>,
    val glossary: List<GlossaryEntry>,
    val sources: List<TextSource>,
    val town: TownHistory?,
    val story: StationStory? = null,
) {
    val isEmpty: Boolean
        get() = events.isEmpty() && glossary.isEmpty() && town == null && story == null
}

data class TownFact(val town: LocalizedText, val text: LocalizedText, val source: TextSource?) {
    companion object {
        fun of(town: TownHistory?): TownFact? =
            town?.highlights?.firstOrNull()?.let { TownFact(town.name, it.text, town.sources.firstOrNull()) }
    }
}

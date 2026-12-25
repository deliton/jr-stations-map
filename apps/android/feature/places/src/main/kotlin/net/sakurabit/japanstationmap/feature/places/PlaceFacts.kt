package net.sakurabit.japanstationmap.feature.places

import androidx.annotation.StringRes
import net.sakurabit.japanstationmap.core.data.LineSummary
import net.sakurabit.japanstationmap.core.data.LocalizedText
import net.sakurabit.japanstationmap.core.data.PlaceDetail
import net.sakurabit.japanstationmap.core.data.PlaceStation
import net.sakurabit.japanstationmap.core.data.TravelDistance
import net.sakurabit.japanstationmap.core.data.YearSpan
import net.sakurabit.japanstationmap.core.design.KeyValue
import net.sakurabit.japanstationmap.core.design.StatValue

data class PlaceStat(val id: String, @param:StringRes val label: Int, val value: StatValue)

object PlaceFacts {
    private const val NAMED_LINES = 2

    val categories: Map<String, LocalizedText> = mapOf(
        "temple" to LocalizedText("寺院", "Temple"),
        "shrine" to LocalizedText("神社", "Shrine"),
        "museum" to LocalizedText("博物館", "Museum"),
        "castle" to LocalizedText("城", "Castle"),
        "food" to LocalizedText("グルメ", "Food"),
        "view" to LocalizedText("展望", "Viewpoint"),
        "garden" to LocalizedText("庭園", "Garden"),
        "park" to LocalizedText("公園", "Park"),
        "nature" to LocalizedText("自然", "Nature"),
        "onsen" to LocalizedText("温泉", "Onsen"),
        "leisure" to LocalizedText("レジャー", "Leisure"),
        "roadside" to LocalizedText("道の駅", "Roadside station"),
        "historic" to LocalizedText("史跡", "Historic site"),
    )

    fun category(data: String): LocalizedText = categories[data] ?: LocalizedText("スポット", "Place")

    fun heritage(data: String?): LocalizedText? = when (data) {
        "world_heritage" -> LocalizedText("ユネスコ世界遺産", "UNESCO World Heritage")
        "national_treasure" -> LocalizedText("国宝", "National Treasure")
        else -> null
    }

    fun eyebrow(place: PlaceDetail): LocalizedText =
        joined(listOfNotNull(category(place.category), heritage(place.heritage)))

    fun subtitle(place: PlaceDetail): LocalizedText? {
        val formal = place.formalName?.let { LocalizedText("正式名称は$it", "Formally $it") }
        val parts = listOfNotNull(formal, place.city)
        return if (parts.isEmpty()) null else joined(parts)
    }

    fun joined(parts: List<LocalizedText>): LocalizedText = LocalizedText(
        japanese = parts.joinToString(" · ") { it.japanese },
        english = parts.joinToString(" · ") { it.english },
    )

    @StringRes
    fun foundedLabel(category: String): Int = when (category) {
        "castle" -> R.string.place_founded_castle
        "museum" -> R.string.place_founded_museum
        "view", "roadside", "onsen" -> R.string.place_founded_business
        "park", "leisure" -> R.string.place_founded_park
        "historic" -> R.string.place_founded_building
        "food" -> R.string.place_founded_food
        else -> R.string.place_founded
    }

    fun stats(content: PlaceContent): List<PlaceStat> {
        val place = content.place
        val founded = place.founded?.toIntOrNull()?.let {
            PlaceStat("founded", foundedLabel(place.category), StatValue.Year(YearSpan(it)))
        }
        val height = place.heightMeters?.let {
            PlaceStat("height", R.string.place_height, StatValue.Distance(TravelDistance.Meters(it)))
        }
        return listOfNotNull(founded, height, content.stations.firstOrNull()?.let { trip(it.link) })
    }

    fun trip(link: PlaceStation): PlaceStat {
        val ferry = link.ferryMinutes
        val minutes = StatValue.Distance(TravelDistance.Walk(ferry ?: link.walkMinutes))
        return if (ferry == null) {
            PlaceStat("walk", R.string.place_walk, minutes)
        } else {
            PlaceStat("ferry", R.string.place_ferry, minutes)
        }
    }

    fun approach(link: PlaceStation, lines: LocalizedText): LocalizedText {
        val ferry = link.ferryMinutes
        return if (ferry == null) {
            LocalizedText(
                japanese = "${lines.japanese} · 徒歩${link.walkMinutes}分",
                english = "${lines.english} · ${link.walkMinutes} min walk",
            )
        } else {
            LocalizedText("${lines.japanese} · フェリー${ferry}分", "${lines.english} · $ferry min by ferry")
        }
    }

    fun paragraphs(text: LocalizedText): List<LocalizedText> {
        val japanese = split(text.japanese)
        val english = split(text.english)
        return if (japanese.size == english.size) japanese.zip(english, ::LocalizedText) else listOf(text)
    }

    private fun split(text: String): List<String> = text.split("\n\n").map { it.trim() }.filter { it.isNotEmpty() }

    fun goodToKnow(content: PlaceContent): List<KeyValue> {
        val note = content.place.notes?.let { KeyValue(LocalizedText("メモ", "Note"), it) }
        val access = content.stations.firstOrNull()?.let {
            KeyValue(LocalizedText("アクセス", "Getting there"), access(it.link))
        }
        return listOfNotNull(note, access)
    }

    fun access(link: PlaceStation): LocalizedText {
        val name = link.station.name
        val ferry = link.ferryMinutes
        return if (ferry == null) {
            LocalizedText(
                japanese = "${name.japanese}から徒歩約${link.walkMinutes}分。",
                english = "About ${link.walkMinutes} min walk from ${name.english}.",
            )
        } else {
            LocalizedText(
                japanese = "${name.japanese}近くの桟橋からフェリーで約${ferry}分。",
                english = "About $ferry min by ferry from the pier near ${name.english}.",
            )
        }
    }

    fun mapsUrl(place: PlaceDetail): String {
        val point = "${place.coordinate.latitude},${place.coordinate.longitude}"
        return "https://www.google.com/maps/search/?api=1&query=$point"
    }

    fun lineSummary(lines: List<LineSummary>): LocalizedText {
        if (lines.isEmpty()) return LocalizedText("JR", "JR")
        val names = lines.take(NAMED_LINES).map { it.name }
        val hasMore = lines.size > NAMED_LINES
        return LocalizedText(
            japanese = names.joinToString("・") { it.japanese } + if (hasMore) "ほか" else "",
            english = (names.map { it.english } + if (hasMore) listOf("and more") else emptyList()).joinToString(", "),
        )
    }
}

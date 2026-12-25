package net.sakurabit.japanstationmap.feature.station

import net.sakurabit.japanstationmap.core.data.LocalizedText
import net.sakurabit.japanstationmap.core.data.OtherLine
import net.sakurabit.japanstationmap.core.data.StationDetail

object StationFacts {
    fun eyebrow(detail: StationDetail): LocalizedText =
        detail.summary.city ?: detail.prefecture ?: detail.summary.name

    fun subtitle(detail: StationDetail): LocalizedText {
        val names = detail.operators.map { it.name }
        return LocalizedText(
            japanese = joined(detail.summary.reading, names.joinToString("・") { it.japanese }),
            english = joined(detail.summary.reading, englishList(names.map { it.english })),
        )
    }

    fun otherLines(lines: List<OtherLine>): LocalizedText? {
        if (lines.isEmpty()) return null
        val japanese = lines.joinToString("、") { (it.operatorName?.japanese ?: "") + it.lineName.japanese }
        val english = lines.map { listOfNotNull(it.operatorName?.english, it.lineName.english).joinToString(" ") }
        return LocalizedText(
            japanese = "この駅にはほかに${japanese}も乗り入れています。",
            english = "Also at this station: ${englishList(english)}.",
        )
    }

    fun englishList(items: List<String>): String = when (items.size) {
        0, 1 -> items.joinToString("")
        2 -> items.joinToString(" and ")
        else -> items.dropLast(1).joinToString(", ") + ", and " + items.last()
    }

    private fun joined(vararg parts: String?): String =
        parts.filterNot { it.isNullOrEmpty() }.joinToString(" · ")
}

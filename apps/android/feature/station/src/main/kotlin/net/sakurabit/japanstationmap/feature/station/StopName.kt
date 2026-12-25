package net.sakurabit.japanstationmap.feature.station

import net.sakurabit.japanstationmap.core.data.LocalizedText

object StopName {
    private val suffixes = listOf(" Station", "駅")

    fun short(name: String): String {
        val suffix = suffixes.firstOrNull { name.endsWith(it) && name.length > it.length } ?: return name
        return name.dropLast(suffix.length)
    }

    fun short(name: LocalizedText): LocalizedText =
        LocalizedText(japanese = short(name.japanese), english = short(name.english))
}

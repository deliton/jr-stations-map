package net.sakurabit.japanstationmap.feature.places

import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.LocalizedText
import net.sakurabit.japanstationmap.core.data.PlaceSummary

object ExploreSample {
    data class Entry(val id: String, val category: String, val name: LocalizedText, val meters: Int, val walk: Int)

    private val walking = listOf(
        Entry("Q1201304", "view", name("京都タワー", "Kyoto Tower"), meters = 222, walk = 4),
        Entry("osm:node/5504886325", "food", name("Kyoto Tower-sando food hall", null), meters = 235, walk = 4),
        Entry("Q910281", "temple", name("東本願寺", "Higashi Hongan-ji Temple"), meters = 585, walk = 9),
        Entry("Q795048", "garden", name("渉成園", "Shōsei Garden"), meters = 774, walk = 12),
        Entry("Q11392320", "shrine", name("六孫王神社", "Rokusonnō Shrine"), meters = 1250, walk = 19),
        Entry("Q147286", "museum", name("京都国立博物館", "Kyoto National Museum"), meters = 1413, walk = 22),
    )

    val tofukuji = Entry("Q2166743", "temple", name("東福寺", "Tōfuku-ji Temple"), meters = 690, walk = 11)

    private val fushimiInari =
        Entry("Q714828", "shrine", name("伏見稲荷大社", "Fushimi Inari-taisha"), meters = 235, walk = 4)

    private val matsuzaki = listOf(
        Entry("Q11528535", "onsen", name("東郷温泉", "Tōgō Onsen"), meters = 308, walk = 5),
        Entry("Q5375437", "leisure", name("燕趙園", "Enchō-en"), meters = 876, walk = 14),
        Entry("Q126123721", "roadside", name("道の駅燕趙園", "Roadside station Enchō-en"), meters = 968, walk = 15),
        Entry("Q3070802", "nature", name("東郷池", "Lake Tōgō"), meters = 1121, walk = 17),
    )

    private val miyajima = listOf(
        Entry("Q191763", "shrine", name("厳島神社", "Itsukushima Shrine"), meters = 2398, walk = 0),
        Entry("Q6764196", "leisure", name("宮島水族館", "Miyajima Public Aquarium"), meters = 2745, walk = 0),
    )

    val onFoot: List<PlaceSummary> = walking.map { place(it) }

    val kyoto: List<PlaceSummary> = onFoot + listOf(
        place(tofukuji, stops = 1, via = LocalizedText("東福寺駅", "Tōfukuji Station")),
        place(fushimiInari, stops = 2, via = LocalizedText("稲荷駅", "Inari Station")),
    )

    val outings: List<PlaceSummary> = matsuzaki.map { place(it) }

    val byFerry: List<PlaceSummary> = miyajima.map { place(it, ferry = 10) }

    val oneCategory: List<PlaceSummary> = onFoot.filter { it.category == "view" }

    fun place(entry: Entry, stops: Int? = null, via: LocalizedText? = null, ferry: Int? = null): PlaceSummary =
        PlaceSummary(
            id = entry.id,
            category = entry.category,
            name = entry.name,
            coordinate = Coordinate(34.9858, 135.7588),
            meters = entry.meters,
            walkMinutes = entry.walk,
            stops = stops,
            via = via,
            ferryMinutes = ferry,
        )

    private fun name(japanese: String, english: String?): LocalizedText = LocalizedText.of(japanese, english)
}

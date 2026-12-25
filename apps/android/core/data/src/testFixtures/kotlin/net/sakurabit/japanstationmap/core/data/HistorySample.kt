package net.sakurabit.japanstationmap.core.data

object HistorySample {
    val stationSource = StationSample.source.copy(
        id = "S1",
        title = "京都駅",
        url = "https://ja.wikipedia.org/wiki/%E4%BA%AC%E9%83%BD%E9%A7%85",
        historyUrl = "https://ja.wikipedia.org/w/index.php?title=%E4%BA%AC%E9%83%BD%E9%A7%85&action=history",
    )

    val events = listOf(
        HistoryEvent(
            year = 1877,
            text = LocalizedText("京都停車場として開業する。", "The station opens as Kyōto Stopping Place."),
            sourceId = "S1",
        ),
        HistoryEvent(
            year = 1964,
            text = LocalizedText(
                japanese = "東海道新幹線の京都駅が開業する。",
                english = "Kyōto Station on the Tōkaidō Shinkansen opens.",
            ),
            sourceId = "S1",
        ),
        HistoryEvent(
            year = 1997,
            text = LocalizedText("京都駅ビルが全面開業する。", "The station building complex fully opens."),
            sourceId = "S1",
        ),
    )

    val town = TownHistory(
        id = "Q1077022",
        name = StationSample.town.name,
        events = listOf(
            HistoryEvent(
                year = 1889,
                text = LocalizedText(
                    japanese = "上京区と下京区を市域とする市制施行により京都市が発足する。",
                    english = "Municipal status takes effect and Kyoto City is established, " +
                        "with the wards including Shimogyō-ku as its territory.",
                ),
                sourceId = "S2",
            ),
        ),
        highlights = listOf(
            TownHighlight(
                title = LocalizedText("都の南側", "The lower side of the capital"),
                text = LocalizedText(
                    japanese = "平安時代末期に京都の南側は下辺と呼ばれ、中世に下京となった。",
                    english = "In the late Heian period, the southern side of Kyōto was called Shimonowatari, " +
                        "and in the medieval period it became a city district.",
                ),
                sourceId = "S2",
            ),
            TownHighlight(
                title = null,
                text = LocalizedText(
                    japanese = "1934年、室戸台風接近による強風で下京区役所が倒壊した。",
                    english = "In 1934, strong winds from an approaching typhoon " +
                        "knocked down the Shimogyō-ku ward office.",
                ),
                sourceId = "S2",
            ),
            StationSample.town.highlights.first(),
        ),
        sources = listOf(StationSample.source),
    )

    val story = StationStory(
        title = LocalizedText("御所の南に十二世紀", "Twelve centuries south of the palace"),
        intro = LocalizedText(
            japanese = "駅は平安京の南の端、かつて正門が建っていたあたりにある。",
            english = "The station sits near the southern edge of the old capital, where its main gate once stood.",
        ),
        today = LocalizedText(
            japanese = "現在の駅ビルは原広司の設計で、1997年に開業した。",
            english = "Kyoto Station's current building, designed by Hiroshi Hara, opened in 1997.",
        ),
    )

    val glossary = listOf(
        GlossaryEntry(
            term = LocalizedText("下京", "Shimogyō"),
            reading = "しもぎょう",
            explanation = LocalizedText(
                japanese = "都の南側の町。今は京都駅がある区の名前。",
                english = "The lower city. Today the ward that holds Kyoto Station.",
            ),
        ),
        GlossaryEntry(
            term = LocalizedText("町家", "町家"),
            reading = "まちや",
            explanation = LocalizedText(
                japanese = "店先のある細長い木造の町家。",
                english = "Narrow wooden townhouses with shop fronts.",
            ),
        ),
    )

    val kyoto = StationHistory(
        events = events,
        glossary = glossary,
        sources = listOf(stationSource),
        town = town,
        story = story,
    )

    val empty = StationHistory(emptyList(), emptyList(), emptyList(), town = null)

    val plain = StationHistory(events, emptyList(), listOf(stationSource), town = null)
}

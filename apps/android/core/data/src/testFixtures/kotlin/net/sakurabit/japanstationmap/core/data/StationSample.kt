package net.sakurabit.japanstationmap.core.data

object StationSample {
    val kyotoSummary = StationSummary(
        id = "Q801046",
        name = LocalizedText("京都駅", "Kyōto Station"),
        reading = "きょうとえき",
        coordinate = Coordinate(34.9858, 135.7588),
        city = LocalizedText("京都市下京区", "Shimogyō-ku, Kyoto"),
    )

    val kyotoLine = line(
        "jr-kyoto",
        LocalizedText("JR京都線", "JR Kyoto Line"),
        "0072BC",
        listOf(LocalizedText("米原", "Maibara"), LocalizedText("大阪", "Ōsaka")),
    )

    val naraLine = line(
        "nara",
        LocalizedText("奈良線", "Nara Line"),
        "B67C2B",
        listOf(LocalizedText("京都", "Kyōto"), LocalizedText("奈良", "Nara")),
    )

    val kyotoLineStops = stops(
        summary("Q801061", "山科駅", "Yamashina Station"),
        summary("Q801046", "京都駅", "Kyōto Station"),
        summary("Q1071821", "西大路駅", "Nishiōji Station"),
        summary("Q1071814", "桂川駅", "Katsuragawa Station"),
    )

    val naraLineStops = stops(
        summary("Q801046", "京都駅", "Kyōto Station"),
        summary("Q1044897", "東福寺駅", "Tōfukuji Station"),
    )

    val profiles = listOf(
        LineProfile(line = kyotoLine, stops = kyotoLineStops),
        LineProfile(line = naraLine, stops = naraLineStops),
    )

    val source = TextSource(
        id = "S2",
        title = "下京区",
        url = "https://ja.wikipedia.org/wiki/%E4%B8%8B%E4%BA%AC%E5%8C%BA",
        historyUrl = "https://ja.wikipedia.org/w/index.php?title=%E4%B8%8B%E4%BA%AC%E5%8C%BA&action=history",
        license = "CC BY-SA 4.0",
        licenseUrl = "https://creativecommons.org/licenses/by-sa/4.0/deed.ja",
        notice = LocalizedText(
            japanese = "この文章はウィキペディア日本語版の記事をもとに、要約・再構成したものです（CC BY-SA 4.0）。",
            english = "Summarized and rewritten from Japanese Wikipedia articles, " +
                "translated from Japanese (CC BY-SA 4.0).",
        ),
    )

    val town = TownHistory(
        id = "Q1077022",
        name = LocalizedText("下京区", "Shimogyō Ward"),
        events = emptyList(),
        highlights = listOf(
            TownHighlight(
                title = null,
                text = LocalizedText(
                    japanese = "中世の下京は商業街区であり、民衆の町であった。",
                    english = "In the medieval period, the southern district was a commercial district " +
                        "and a town of the common people.",
                ),
                sourceId = "S2",
            ),
        ),
        sources = listOf(source),
    )

    val kyoto = StationDetail(
        summary = kyotoSummary,
        prefecture = LocalizedText("京都府", "Kyoto Prefecture"),
        opened = "1877-02-05",
        buildingYear = 1997,
        about = LocalizedText(
            japanese = "京都駅は、京都市下京区にある駅である。",
            english = "Kyōto Station is a station in Shimogyō-ku, Kyoto.",
        ),
        codes = listOf("JR-A31"),
        operators = listOf(
            StationOperator("jr-central", LocalizedText("JR東海", "JR Central")),
            StationOperator("jr-west", LocalizedText("JR西日本", "JR West")),
        ),
        lines = listOf(StationLine(kyotoLine, "JR-A31"), StationLine(naraLine, "JR-D01")),
        otherLines = listOf(
            OtherLine(LocalizedText("京都市", "Kyoto City"), LocalizedText("烏丸線", "Karasuma Line")),
        ),
        photos = emptyList(),
    )

    val bare = StationDetail(
        summary = StationSummary(
            id = "x",
            name = LocalizedText("某駅", "Some Station"),
            reading = null,
            coordinate = Coordinate(35.0, 135.0),
            city = null,
        ),
        prefecture = null,
        opened = null,
        buildingYear = null,
        about = null,
        codes = emptyList(),
        operators = emptyList(),
        lines = emptyList(),
        otherLines = emptyList(),
        photos = emptyList(),
    )

    fun summary(id: String, japanese: String, english: String) = StationSummary(
        id = id,
        name = LocalizedText(japanese, english),
        reading = null,
        coordinate = Coordinate(34.98, 135.75),
        city = LocalizedText("京都市下京区", "Shimogyō-ku, Kyoto"),
    )

    fun line(id: String, name: LocalizedText, hex: String, ends: List<LocalizedText>) = LineSummary(
        id = id,
        name = name,
        colorHex = hex,
        kind = if (name.japanese.endsWith("新幹線")) LineKind.Shinkansen else LineKind.Conventional,
        operatorName = LocalizedText("西日本旅客鉄道", "JR West"),
        towardStart = ends.first(),
        towardEnd = ends.last(),
    )

    fun stops(vararg stations: StationSummary): List<LineStop> =
        stations.mapIndexed { index, station -> LineStop(station = station, sequence = index + 1, code = null) }
}

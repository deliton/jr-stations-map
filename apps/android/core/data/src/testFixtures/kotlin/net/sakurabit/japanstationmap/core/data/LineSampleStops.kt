package net.sakurabit.japanstationmap.core.data

object LineSampleStops {
    const val BIWAKO_ID = "Q804135-jr-west"
    const val KYOTO_ID = "Q1195820-jr-west"
    const val KOBE_ID = "Q613302-jr-west"
    const val JUNCTION = "Q6357196"

    val naraStops: List<LineStop> = listOf(
        stop(1, "Q801046", LocalizedText("京都駅", "Kyōto Station"), Coordinate(34.985556, 135.758611), "D01"),
        stop(2, "Q1044897", LocalizedText("東福寺駅", "Tōfukuji Station"), Coordinate(34.981194, 135.770167), "D02"),
        stop(3, "Q510674", LocalizedText("稲荷駅", "Inari Station"), Coordinate(34.966833, 135.77085), "D03"),
        stop(4, "Q1048325", LocalizedText("JR藤森駅", "JR Fujinomori Station"), Coordinate(34.948333, 135.775833), "D04"),
        stop(5, "Q1048827", LocalizedText("桃山駅", "Momoyama Station"), Coordinate(34.9326, 135.7715), "D05"),
        stop(6, "Q1134785", LocalizedText("六地蔵駅", "Rokujizō Station"), Coordinate(34.933228, 135.796554), "D06"),
        stop(7, "Q1049419", LocalizedText("木幡駅", "Kohata Station"), Coordinate(34.924939, 135.798856), "D07"),
        stop(
            8,
            "Q1048988",
            LocalizedText("黄檗駅 (JR西日本)", "Ōbaku Station (JR West)"),
            Coordinate(34.9133, 135.8032),
            "D08",
        ),
        stop(9, "Q1049000", LocalizedText("宇治駅", "Uji Station"), Coordinate(34.8904, 135.801), "D09"),
        stop(10, "Q1049411", LocalizedText("JR小倉駅", "JR Ogura Station"), Coordinate(34.889167, 135.785833), "D10"),
        stop(11, "Q974100", LocalizedText("新田駅", "Shinden Station"), Coordinate(34.874167, 135.780556), "D11"),
        stop(12, "Q1049427", LocalizedText("城陽駅", "Jōyō Station"), Coordinate(34.8561, 135.7804), "D12"),
        stop(13, "Q1049403", LocalizedText("長池駅", "Nagaike Station"), Coordinate(34.8424, 135.79), "D13"),
        stop(
            14,
            "Q1048994",
            LocalizedText("山城青谷駅", "Yamashiro-Aodani Station"),
            Coordinate(34.828472, 135.799922),
            "D14",
        ),
        stop(15, "Q591754", LocalizedText("山城多賀駅", "Yamashiro-Taga Station"), Coordinate(34.817875, 135.806044), "D15"),
        stop(16, "Q1049014", LocalizedText("玉水駅", "Tamamizu Station"), Coordinate(34.800175, 135.806922), "D16"),
        stop(17, "Q1049005", LocalizedText("棚倉駅", "Tanakura Station"), Coordinate(34.774708, 135.816183), "D17"),
        stop(18, "Q1049010", LocalizedText("上狛駅", "Kamikoma Station"), Coordinate(34.7506, 135.8213), "D18"),
        stop(19, "Q1131666", LocalizedText("木津駅", "Kizu Station"), Coordinate(34.735942, 135.824919), "D19"),
        stop(20, "Q1043313", LocalizedText("平城山駅", "Narayama Station"), Coordinate(34.710697, 135.810489), "D20"),
        stop(21, "Q1150978", LocalizedText("奈良駅", "Nara Station"), Coordinate(34.680661, 135.819022), "D21"),
    )

    val kyotoStops: List<LineStop> = listOf(
        stop(1, "Q801046", LocalizedText("京都駅", "Kyōto Station"), Coordinate(34.985556, 135.758611), "A31"),
        stop(2, "Q1071821", LocalizedText("西大路駅", "Nishiōji Station"), Coordinate(34.981111, 135.732222), "A32"),
        stop(3, "Q1071814", LocalizedText("桂川駅", "Katsuragawa Station"), Coordinate(34.964503, 135.710378), "A33"),
        stop(4, "Q1037060", LocalizedText("向日町駅", "Mukōmachi Station"), Coordinate(34.955, 135.709444), "A34"),
        stop(5, "Q780734", LocalizedText("長岡京駅", "Nagaokakyō Station"), Coordinate(34.923517, 135.700697), "A35"),
        stop(6, "Q1037335", LocalizedText("山崎駅", "Yamazaki Station"), Coordinate(34.8925, 135.68), "A36"),
        stop(7, "Q1037054", LocalizedText("島本駅", "Shimamoto Station"), Coordinate(34.88058, 135.66271), "A37"),
        stop(8, "Q1071995", LocalizedText("高槻駅", "Takatsuki Station"), Coordinate(34.851667, 135.617778), "A38"),
        stop(9, "Q59513", LocalizedText("摂津富田駅", "Settsu-Tonda Station"), Coordinate(34.83767, 135.59335), "A39"),
        stop(10, "Q11226302", LocalizedText("JR総持寺駅", "JR-Sōjiji Station"), Coordinate(34.8286, 135.578), "A40"),
        stop(11, "Q1072931", LocalizedText("茨木駅", "Ibaraki Station"), Coordinate(34.815353, 135.562244), "A41"),
        stop(12, "Q59511", LocalizedText("千里丘駅", "Senrioka Station"), Coordinate(34.7917, 135.5515), "A42"),
        stop(13, "Q59515", LocalizedText("岸辺駅", "Kishibe Station"), Coordinate(34.7766, 135.5416), "A43"),
        stop(14, "Q59351", LocalizedText("吹田駅", "Suita Station"), Coordinate(34.763175, 135.523669), "A44"),
        stop(15, "Q1195539", LocalizedText("東淀川駅", "Higashi-Yodogawa Station"), Coordinate(34.7392, 135.5041), "A45"),
        stop(16, "Q801438", LocalizedText("新大阪駅", "Shin‐Ōsaka Station"), Coordinate(34.733611, 135.5), "A46"),
        stop(17, "Q801694", LocalizedText("大阪駅", "Ōsaka Station"), Coordinate(34.7025, 135.496111), "A47"),
    )

    val tokaidoStops: List<LineStop> = listOf(
        stop(
            1,
            "Q801158",
            LocalizedText("米原駅", "Maibara Station"),
            Coordinate(35.314181, 136.290489),
            "A12",
        ).copy(coveredBy = BIWAKO_ID),
        stop(
            2,
            "Q1131151",
            LocalizedText("彦根駅", "Hikone Station"),
            Coordinate(35.272531, 136.263428),
            "A13",
        ).copy(coveredBy = BIWAKO_ID),
        stop(
            19,
            "Q1073287",
            LocalizedText("山科駅", "Yamashina Station"),
            Coordinate(34.992222, 135.817222),
            "A30",
        ).copy(coveredBy = BIWAKO_ID),
        stop(
            20,
            "Q801046",
            LocalizedText("京都駅", "Kyōto Station"),
            Coordinate(34.985556, 135.758611),
            "A31",
        ).copy(coveredBy = KYOTO_ID),
        stop(
            27,
            "Q1071995",
            LocalizedText("高槻駅", "Takatsuki Station"),
            Coordinate(34.851667, 135.617778),
            "A38",
        ).copy(coveredBy = KYOTO_ID),
        stop(
            36,
            "Q801694",
            LocalizedText("大阪駅", "Ōsaka Station"),
            Coordinate(34.7025, 135.496111),
            "A47",
        ).copy(coveredBy = KYOTO_ID),
        stop(
            50,
            "Q14616729",
            LocalizedText("三ノ宮駅", "Sannomiya Station"),
            Coordinate(34.694722, 135.195),
            "A61",
        ).copy(coveredBy = KOBE_ID),
        stop(
            52,
            "Q1072984",
            LocalizedText("神戸駅", "Kōbe Station"),
            Coordinate(34.679444, 135.178056),
            "A63",
        ).copy(coveredBy = KOBE_ID),
    )

    val suigunMain: List<LineStop> = listOf(
        stop(1, "Q909499", LocalizedText("水戸駅", "Mito Station"), Coordinate(36.370903, 140.475933), null),
        stop(6, "Q6960095", LocalizedText("中菅谷駅", "Naka-Sugaya Station"), Coordinate(36.445583, 140.492917), null),
        stop(7, "Q6357196", LocalizedText("上菅谷駅", "Kami-Sugaya Station"), Coordinate(36.455361, 140.493194), null),
        stop(8, "Q5871600", LocalizedText("常陸鴻巣駅", "Hitachi-Kōnosu Station"), Coordinate(36.4725, 140.467417), null),
        stop(20, "Q11481693", LocalizedText("常陸大子駅", "Hitachi-Daigo Station"), Coordinate(36.770972, 140.350806), null),
        stop(41, "Q385879", LocalizedText("郡山駅", "Kōriyama Station"), Coordinate(37.397778, 140.388333), null),
    )

    val suigunBranch: List<LineStop> = listOf(
        stop(42, "Q6862962", LocalizedText("南酒出駅", "Minami-Sakaide Station"), Coordinate(36.477361, 140.498472), null),
        stop(43, "Q7068845", LocalizedText("額田駅", "Nukada Station"), Coordinate(36.485694, 140.503444), null),
        stop(44, "Q6379532", LocalizedText("河合駅", "Kawai Station"), Coordinate(36.508306, 140.517083), null),
        stop(45, "Q8046691", LocalizedText("谷河原駅", "Yagawara Station"), Coordinate(36.519917, 140.525028), null),
        stop(46, "Q1305575", LocalizedText("常陸太田駅", "Hitachi-Ōta Station"), Coordinate(36.531194, 140.527889), null),
    )

    val suigunStops: List<LineStop> = suigunMain + suigunBranch.map { it.copy(branch = JUNCTION) }

    fun stop(sequence: Int, id: String, name: LocalizedText, coordinate: Coordinate, code: String?): LineStop =
        LineStop(
            station = StationSummary(id, name, reading = null, coordinate = coordinate, city = null),
            sequence = sequence,
            code = code?.let { "JR-$it" },
        )
}

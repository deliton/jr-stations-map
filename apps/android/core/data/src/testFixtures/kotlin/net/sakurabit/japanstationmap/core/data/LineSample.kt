package net.sakurabit.japanstationmap.core.data

object LineSample {
    val naraLine = line("Q1157044-jr-west", LocalizedText("奈良線", "Nara Line"), "B67C2B", "京都 Kyōto 奈良 Nara")
    val kyotoLine =
        line(LineSampleStops.KYOTO_ID, LocalizedText("JR京都線", "JR Kyoto Line"), "0072BC", "京都 Kyōto 大阪 Ōsaka")
    val tokaidoLine =
        line("Q1190152-jr-west", LocalizedText("東海道本線", "Tōkaidō Main Line"), "FFA500", "米原 Maibara 神戸 Kōbe")
    val biwakoLine =
        line(LineSampleStops.BIWAKO_ID, LocalizedText("琵琶湖線", "Biwako Line"), "0072BC", "長浜 Nagahama 京都 Kyōto")
    val kobeLine =
        line(LineSampleStops.KOBE_ID, LocalizedText("JR神戸線", "JR Kobe Line"), "0072BC", "大阪 Ōsaka 姫路 Himeji")
    val suigunLine = line("Q1056202-jr-east", LocalizedText("水郡線", "Suigun Line"), "008000", "水戸 Mito 郡山 Kōriyama")

    private val network = TraceGeometry.pieces(LineSampleShapes.kansaiNetwork)

    val nara = traced(
        LineProfile(naraLine, LineSampleStops.naraStops, symbol = "D", shape = LineSampleShapes.naraShape),
        LineSampleShapes.naraBorrowed,
        network
    )

    val kyoto = traced(
        LineProfile(
            line = kyotoLine,
            stops = LineSampleStops.kyotoStops,
            symbol = "A",
            isPopularName = true,
            sections = listOf(
                LineSection(
                    sequence = 1,
                    line = tokaidoLine,
                    start = LocalizedText("京都駅", "Kyōto Station"),
                    end = LocalizedText("大阪駅", "Ōsaka Station")
                )
            ),
            shape = LineSampleShapes.kyotoShape
        ),
        LineSampleShapes.kyotoBorrowed,
        network
    )

    val tokaido = traced(
        LineProfile(
            line = tokaidoLine,
            stops = LineSampleStops.tokaidoStops,
            symbol = "A",
            covering = listOf(biwakoLine, kyotoLine, kobeLine)
        )
    )

    val suigun = traced(
        LineProfile(
            line = suigunLine,
            stops = LineSampleStops.suigunStops,
            branchNames = mapOf(LineSampleStops.JUNCTION to LocalizedText("上菅谷駅", "Kami-Sugaya Station"))
        )
    )

    fun traced(
        profile: LineProfile,
        borrowed: List<String> = emptyList(),
        network: List<List<Coordinate>> = emptyList()
    ): LineProfile {
        val trace = LineTrace.plan(profile, TraceGeometry.pieces(profile.shape)) { _, _ ->
            TraceGeometry.pieces(borrowed)
        }
        return profile.copy(trace = trace.copy(nearby = network))
    }

    private fun line(id: String, name: LocalizedText, hex: String, ends: String): LineSummary {
        val (startJapanese, startEnglish, endJapanese, endEnglish) = ends.split(" ")
        return LineSummary(
            id = id,
            name = name,
            colorHex = hex,
            kind = LineKind.Conventional,
            operatorName = if (id.endsWith("jr-east")) {
                LocalizedText("東日本旅客鉄道", "JR East")
            } else {
                LocalizedText("西日本旅客鉄道", "JR West")
            },
            towardStart = LocalizedText(startJapanese, startEnglish),
            towardEnd = LocalizedText(endJapanese, endEnglish)
        )
    }
}

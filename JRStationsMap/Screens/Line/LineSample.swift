import Foundation

enum LineSample {
    static let biwakoID = "Q804135-jr-west"
    static let kyotoID = "Q1195820-jr-west"
    static let kobeID = "Q613302-jr-west"
    static let junction = "Q6357196"

    static func line(
        _ id: String, _ japanese: String, _ english: String, _ hex: String, ends: [String]
    ) -> LineSummary {
        LineSummary(
            id: id,
            name: LocalizedText(japanese: japanese, english: english),
            colorHex: hex,
            kind: .conventional,
            operatorName: id.hasSuffix("jr-east")
                ? LocalizedText(japanese: "東日本旅客鉄道", english: "JR East")
                : LocalizedText(japanese: "西日本旅客鉄道", english: "JR West"),
            towardStart: LocalizedText(japanese: ends[0], english: ends[1]),
            towardEnd: LocalizedText(japanese: ends[2], english: ends[3])
        )
    }

    static func stop(
        _ sequence: Int, _ id: String, _ names: [String], at location: [Double], _ code: String?
    ) -> LineStop {
        LineStop(
            station: StationSummary(
                id: id,
                name: LocalizedText(japanese: names[0], english: names[1]),
                reading: nil,
                coordinate: Coordinate(latitude: location[0], longitude: location[1]),
                city: nil
            ),
            sequence: sequence,
            code: code.map { "JR-" + $0 }
        )
    }

    static let naraLine = line("Q1157044-jr-west", "奈良線", "Nara Line", "B67C2B", ends: ["京都", "Kyōto", "奈良", "Nara"])
    static let kyotoLine = line(kyotoID, "JR京都線", "JR Kyoto Line", "0072BC", ends: ["京都", "Kyōto", "大阪", "Ōsaka"])
    static let tokaidoLine = line(
        "Q1190152-jr-west", "東海道本線", "Tōkaidō Main Line", "FFA500", ends: ["米原", "Maibara", "神戸", "Kōbe"]
    )
    static let biwakoLine = line(biwakoID, "琵琶湖線", "Biwako Line", "0072BC", ends: ["長浜", "Nagahama", "京都", "Kyōto"])
    static let kobeLine = line(kobeID, "JR神戸線", "JR Kobe Line", "0072BC", ends: ["大阪", "Ōsaka", "姫路", "Himeji"])
    static let suigunLine = line(
        "Q1056202-jr-east", "水郡線", "Suigun Line", "008000", ends: ["水戸", "Mito", "郡山", "Kōriyama"]
    )

    static let naraShape = [
        #"q`_sEag_|Xq^uAaMv@akB|i@iTlAiJhHoIvB_K\oP_Bqt@}BqLv@ehA|e@qZzOihA`AcWeDg"#,
        #"NrBg{@fWke@td@cGfAwR?eUzFiF|FcQph@oBjCgFxCmk@vQwf@rW}IlB{FA_q@sIoRm@iVWk"#,
        #"SvDgG?sGyAk]oPkGcG}BcKf@ej@gAuX}CyPyIkQ}SwZcIkEaIMibBza@gf@b[cKRql@eFiE`"#,
        #"@wF`DoDnGcHhYcAjOvB~ZnBbGnJfOz@dGQbH}F~r@oCrG_HbG}JbCsHeBoe@sa@_^uOad@uE"#,
        #"qIb@sJxDmb@h[_L~EgsAhC_IzAuThW^br@aA~S"#,
    ]

    static let naraBorrowed = [
        #"}b`sEqo_|XzInDbm@fDhHtA`z@|r@|GfDnb@pLz\h^vGnC s|{rE}h}{Xnb@pLz\h^vGnCrL"#,
        #"mAvWuO`k@yMve@cl@hG_E|KGz_@pO|H`H"#,
    ]

    static let kyotoShape = [
        #"o~wrEw``zXu@v_@ cbptEgnq{XNrOgAel@JuMj@fj@`A_TO_V qtxrEso~yX`HnImG}I a}p"#,
        #"tEcio{XzM{AdGsGjC_h@rAzo@nQp}@bz@jnBxGjJpIhHlXhKbFn@dfCzEpUdE|wCzgAnNzI~"#,
        #"c@de@dLpIjMbF~d@jKvFzChJpP~Hhi@hEjKzEpGvz@ft@r_Ana@|QlS`HnQnu@`sCrRtg@ji"#,
        #"@hkAjaCj_FfH|LdJnJrn@re@hcBhe@fiBty@pOdO`yApsBfkAduAfLfK`gAh`@jP|EtO`CxQ"#,
        #"Gtc@kIbd@Y`iArLpGxFnQfj@}KyWyA{KjOfd@_IaUz@iAf`@l|@uDwHmHqIqRsPeIcAsTlAs"#,
        #"RsHcI}KyGw]{HgGys@Z{\`I{Ts@NxA|JS }~asEkfbzXf@nM|BxG~CtDnrAxd@lJn@mPeC"#,
    ]

    static let kyotoBorrowed = [#"ybptEcmt{Xa@haAzC`}AlKdm@dHpVvz@llBrNlN"#]

    static let nara = traced(
        LineProfile(line: naraLine, stops: naraStops, symbol: "D", shape: pieces(naraShape)),
        borrowing: pieces(naraBorrowed), near: TraceGeometry.pieces(pieces(kansaiNetwork))
    )

    static let kyoto = traced(
        LineProfile(
            line: kyotoLine, stops: kyotoStops, symbol: "A", isPopularName: true,
            sections: [
                LineSection(
                    sequence: 1, line: tokaidoLine,
                    start: LocalizedText(japanese: "京都駅", english: "Kyōto Station"),
                    end: LocalizedText(japanese: "大阪駅", english: "Ōsaka Station")
                )
            ],
            shape: pieces(kyotoShape)
        ),
        borrowing: pieces(kyotoBorrowed), near: TraceGeometry.pieces(pieces(kansaiNetwork))
    )

    static let tokaido = traced(
        LineProfile(
            line: tokaidoLine, stops: tokaidoStops, symbol: "A", covering: [biwakoLine, kyotoLine, kobeLine]
        )
    )

    static let suigun = traced(
        LineProfile(
            line: suigunLine, stops: suigunStops,
            branchNames: [junction: LocalizedText(japanese: "上菅谷駅", english: "Kami-Sugaya Station")]
        )
    )

    static func pieces(_ chunks: [String]) -> [String] {
        chunks.joined().split(separator: " ").map(String.init)
    }

    static func traced(
        _ profile: LineProfile, borrowing borrowed: [String] = [], near network: [[Coordinate]] = []
    ) -> LineProfile {
        var traced = profile
        traced.trace = LineTrace.plan(profile, own: TraceGeometry.pieces(profile.shape)) { _, _ in
            TraceGeometry.pieces(borrowed)
        }
        traced.trace.nearby = network
        return traced
    }

    static let naraStops: [LineStop] = [
        stop(1, "Q801046", ["京都駅", "Kyōto Station"], at: [34.985556, 135.758611], "D01"),
        stop(2, "Q1044897", ["東福寺駅", "Tōfukuji Station"], at: [34.981194, 135.770167], "D02"),
        stop(3, "Q510674", ["稲荷駅", "Inari Station"], at: [34.966833, 135.77085], "D03"),
        stop(4, "Q1048325", ["JR藤森駅", "JR Fujinomori Station"], at: [34.948333, 135.775833], "D04"),
        stop(5, "Q1048827", ["桃山駅", "Momoyama Station"], at: [34.9326, 135.7715], "D05"),
        stop(6, "Q1134785", ["六地蔵駅", "Rokujizō Station"], at: [34.933228, 135.796554], "D06"),
        stop(7, "Q1049419", ["木幡駅", "Kohata Station"], at: [34.924939, 135.798856], "D07"),
        stop(8, "Q1048988", ["黄檗駅 (JR西日本)", "Ōbaku Station (JR West)"], at: [34.9133, 135.8032], "D08"),
        stop(9, "Q1049000", ["宇治駅", "Uji Station"], at: [34.8904, 135.801], "D09"),
        stop(10, "Q1049411", ["JR小倉駅", "JR Ogura Station"], at: [34.889167, 135.785833], "D10"),
        stop(11, "Q974100", ["新田駅", "Shinden Station"], at: [34.874167, 135.780556], "D11"),
        stop(12, "Q1049427", ["城陽駅", "Jōyō Station"], at: [34.8561, 135.7804], "D12"),
        stop(13, "Q1049403", ["長池駅", "Nagaike Station"], at: [34.8424, 135.79], "D13"),
        stop(14, "Q1048994", ["山城青谷駅", "Yamashiro-Aodani Station"], at: [34.828472, 135.799922], "D14"),
        stop(15, "Q591754", ["山城多賀駅", "Yamashiro-Taga Station"], at: [34.817875, 135.806044], "D15"),
        stop(16, "Q1049014", ["玉水駅", "Tamamizu Station"], at: [34.800175, 135.806922], "D16"),
        stop(17, "Q1049005", ["棚倉駅", "Tanakura Station"], at: [34.774708, 135.816183], "D17"),
        stop(18, "Q1049010", ["上狛駅", "Kamikoma Station"], at: [34.7506, 135.8213], "D18"),
        stop(19, "Q1131666", ["木津駅", "Kizu Station"], at: [34.735942, 135.824919], "D19"),
        stop(20, "Q1043313", ["平城山駅", "Narayama Station"], at: [34.710697, 135.810489], "D20"),
        stop(21, "Q1150978", ["奈良駅", "Nara Station"], at: [34.680661, 135.819022], "D21"),
    ]

    static let kyotoStops: [LineStop] = [
        stop(1, "Q801046", ["京都駅", "Kyōto Station"], at: [34.985556, 135.758611], "A31"),
        stop(2, "Q1071821", ["西大路駅", "Nishiōji Station"], at: [34.981111, 135.732222], "A32"),
        stop(3, "Q1071814", ["桂川駅", "Katsuragawa Station"], at: [34.964503, 135.710378], "A33"),
        stop(4, "Q1037060", ["向日町駅", "Mukōmachi Station"], at: [34.955, 135.709444], "A34"),
        stop(5, "Q780734", ["長岡京駅", "Nagaokakyō Station"], at: [34.923517, 135.700697], "A35"),
        stop(6, "Q1037335", ["山崎駅", "Yamazaki Station"], at: [34.8925, 135.68], "A36"),
        stop(7, "Q1037054", ["島本駅", "Shimamoto Station"], at: [34.88058, 135.66271], "A37"),
        stop(8, "Q1071995", ["高槻駅", "Takatsuki Station"], at: [34.851667, 135.617778], "A38"),
        stop(9, "Q59513", ["摂津富田駅", "Settsu-Tonda Station"], at: [34.83767, 135.59335], "A39"),
        stop(10, "Q11226302", ["JR総持寺駅", "JR-Sōjiji Station"], at: [34.8286, 135.578], "A40"),
        stop(11, "Q1072931", ["茨木駅", "Ibaraki Station"], at: [34.815353, 135.562244], "A41"),
        stop(12, "Q59511", ["千里丘駅", "Senrioka Station"], at: [34.7917, 135.5515], "A42"),
        stop(13, "Q59515", ["岸辺駅", "Kishibe Station"], at: [34.7766, 135.5416], "A43"),
        stop(14, "Q59351", ["吹田駅", "Suita Station"], at: [34.763175, 135.523669], "A44"),
        stop(15, "Q1195539", ["東淀川駅", "Higashi-Yodogawa Station"], at: [34.7392, 135.5041], "A45"),
        stop(16, "Q801438", ["新大阪駅", "Shin‐Ōsaka Station"], at: [34.733611, 135.5], "A46"),
        stop(17, "Q801694", ["大阪駅", "Ōsaka Station"], at: [34.7025, 135.496111], "A47"),
    ]

    static let tokaidoStops: [LineStop] = [
        stop(1, "Q801158", ["米原駅", "Maibara Station"], at: [35.314181, 136.290489], "A12").covered(by: biwakoID),
        stop(2, "Q1131151", ["彦根駅", "Hikone Station"], at: [35.272531, 136.263428], "A13").covered(by: biwakoID),
        stop(19, "Q1073287", ["山科駅", "Yamashina Station"], at: [34.992222, 135.817222], "A30").covered(by: biwakoID),
        stop(20, "Q801046", ["京都駅", "Kyōto Station"], at: [34.985556, 135.758611], "A31").covered(by: kyotoID),
        stop(27, "Q1071995", ["高槻駅", "Takatsuki Station"], at: [34.851667, 135.617778], "A38").covered(by: kyotoID),
        stop(36, "Q801694", ["大阪駅", "Ōsaka Station"], at: [34.7025, 135.496111], "A47").covered(by: kyotoID),
        stop(50, "Q14616729", ["三ノ宮駅", "Sannomiya Station"], at: [34.694722, 135.195], "A61").covered(by: kobeID),
        stop(52, "Q1072984", ["神戸駅", "Kōbe Station"], at: [34.679444, 135.178056], "A63").covered(by: kobeID),
    ]

    static let suigunStops = suigunMain + suigunBranch.map { $0.branching(from: junction) }

    static let suigunMain: [LineStop] = [
        stop(1, "Q909499", ["水戸駅", "Mito Station"], at: [36.370903, 140.475933], nil),
        stop(6, "Q6960095", ["中菅谷駅", "Naka-Sugaya Station"], at: [36.445583, 140.492917], nil),
        stop(7, "Q6357196", ["上菅谷駅", "Kami-Sugaya Station"], at: [36.455361, 140.493194], nil),
        stop(8, "Q5871600", ["常陸鴻巣駅", "Hitachi-Kōnosu Station"], at: [36.4725, 140.467417], nil),
        stop(20, "Q11481693", ["常陸大子駅", "Hitachi-Daigo Station"], at: [36.770972, 140.350806], nil),
        stop(41, "Q385879", ["郡山駅", "Kōriyama Station"], at: [37.397778, 140.388333], nil),
    ]

    static let suigunBranch: [LineStop] = [
        stop(42, "Q6862962", ["南酒出駅", "Minami-Sakaide Station"], at: [36.477361, 140.498472], nil),
        stop(43, "Q7068845", ["額田駅", "Nukada Station"], at: [36.485694, 140.503444], nil),
        stop(44, "Q6379532", ["河合駅", "Kawai Station"], at: [36.508306, 140.517083], nil),
        stop(45, "Q8046691", ["谷河原駅", "Yagawara Station"], at: [36.519917, 140.525028], nil),
        stop(46, "Q1305575", ["常陸太田駅", "Hitachi-Ōta Station"], at: [36.531194, 140.527889], nil),
    ]
}

extension LineStop {
    func covered(by line: String) -> LineStop {
        var stop = self
        stop.coveredBy = line
        return stop
    }

    func branching(from junction: String) -> LineStop {
        var stop = self
        stop.branch = junction
        return stop
    }
}

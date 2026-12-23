import Foundation

enum StationSample {
    static func summary(_ id: String, _ japanese: String, _ english: String) -> StationSummary {
        StationSummary(
            id: id,
            name: LocalizedText(japanese: japanese, english: english),
            reading: nil,
            coordinate: Coordinate(latitude: 34.98, longitude: 135.75),
            city: LocalizedText(japanese: "京都市下京区", english: "Shimogyō-ku, Kyoto")
        )
    }

    static let kyotoSummary = StationSummary(
        id: "Q801046",
        name: LocalizedText(japanese: "京都駅", english: "Kyōto Station"),
        reading: "きょうとえき",
        coordinate: Coordinate(latitude: 34.9858, longitude: 135.7588),
        city: LocalizedText(japanese: "京都市下京区", english: "Shimogyō-ku, Kyoto")
    )

    static func line(
        _ id: String, _ name: LocalizedText, _ hex: String, _ ends: (LocalizedText, LocalizedText)
    ) -> LineSummary {
        LineSummary(
            id: id,
            name: name,
            colorHex: hex,
            kind: name.japanese.hasSuffix("新幹線") ? .shinkansen : .conventional,
            operatorName: LocalizedText(japanese: "西日本旅客鉄道", english: "JR West"),
            towardStart: ends.0,
            towardEnd: ends.1
        )
    }

    static let kyotoLine = line(
        "jr-kyoto", LocalizedText(japanese: "JR京都線", english: "JR Kyoto Line"), "0072BC",
        (LocalizedText(japanese: "米原", english: "Maibara"), LocalizedText(japanese: "大阪", english: "Ōsaka"))
    )
    static let naraLine = line(
        "nara", LocalizedText(japanese: "奈良線", english: "Nara Line"), "B67C2B",
        (LocalizedText(japanese: "京都", english: "Kyōto"), LocalizedText(japanese: "奈良", english: "Nara"))
    )

    struct Stop {
        let id: String
        let japanese: String
        let english: String
    }

    static func stops(_ names: [Stop]) -> [LineStop] {
        names.enumerated().map { index, name in
            LineStop(station: summary(name.id, name.japanese, name.english), sequence: index + 1, code: nil)
        }
    }

    static let kyotoStop = Stop(id: "Q801046", japanese: "京都駅", english: "Kyōto Station")

    static let kyotoLineStops = [
        Stop(id: "Q801061", japanese: "山科駅", english: "Yamashina Station"), kyotoStop,
        Stop(id: "Q1071821", japanese: "西大路駅", english: "Nishiōji Station"),
        Stop(id: "Q1071814", japanese: "桂川駅", english: "Katsuragawa Station"),
    ]

    static var lines: [StationLineItem] {
        [
            StationLineItem(
                profile: LineProfile(line: kyotoLine, stops: stops(kyotoLineStops)), stationID: kyotoSummary.id
            ),
            StationLineItem(
                profile: LineProfile(
                    line: naraLine,
                    stops: stops([kyotoStop, Stop(id: "Q1044897", japanese: "東福寺駅", english: "Tōfukuji Station")])
                ),
                stationID: kyotoSummary.id
            ),
        ].compactMap { $0 }
    }

    static let source = TextSource(
        id: "S2",
        title: "下京区",
        url: URL(string: "https://ja.wikipedia.org/wiki/%E4%B8%8B%E4%BA%AC%E5%8C%BA"),
        historyURL: URL(
            string: "https://ja.wikipedia.org/w/index.php?title=%E4%B8%8B%E4%BA%AC%E5%8C%BA&action=history"
        ),
        license: "CC BY-SA 4.0",
        licenseURL: URL(string: "https://creativecommons.org/licenses/by-sa/4.0/deed.ja"),
        notice: LocalizedText(
            japanese: "この文章はウィキペディア日本語版の記事をもとに、要約・再構成したものです（CC BY-SA 4.0）。",
            english: "Summarized and rewritten from Japanese Wikipedia articles, "
                + "translated from Japanese (CC BY-SA 4.0)."
        )
    )

    static let town = TownHistory(
        id: "Q1077022",
        name: LocalizedText(japanese: "下京区", english: "Shimogyō Ward"),
        events: [],
        highlights: [
            TownHighlight(
                text: LocalizedText(
                    japanese: "中世の下京は商業街区であり、民衆の町であった。",
                    english: "In the medieval period, the southern district was a commercial district "
                        + "and a town of the common people."
                ),
                sourceID: "S2"
            )
        ],
        sources: [source]
    )

    static let kyoto = StationDetail(
        summary: kyotoSummary,
        prefecture: LocalizedText(japanese: "京都府", english: "Kyoto Prefecture"),
        opened: "1877-02-05",
        buildingYear: 1997,
        about: LocalizedText(
            japanese: "京都駅は、京都市下京区にある駅である。",
            english: "Kyōto Station is a station in Shimogyō-ku, Kyoto."
        ),
        codes: ["JR-A31"],
        operators: [
            StationOperator(id: "jr-central", name: LocalizedText(japanese: "JR東海", english: "JR Central")),
            StationOperator(id: "jr-west", name: LocalizedText(japanese: "JR西日本", english: "JR West")),
        ],
        lines: [StationLine(line: kyotoLine, code: "JR-A31"), StationLine(line: naraLine, code: "JR-D01")],
        otherLines: [
            OtherLine(
                operatorName: LocalizedText(japanese: "京都市", english: "Kyoto City"),
                lineName: LocalizedText(japanese: "烏丸線", english: "Karasuma Line")
            )
        ],
        photos: []
    )

    static func hub(lines count: Int) -> SelectedStation {
        SelectedStation(
            id: kyoto.id, name: kyotoSummary.name.withoutStation, coordinate: kyotoSummary.coordinate,
            lines: Array(RailLine.kyotoStation.prefix(count))
        )
    }

    static var content: StationContent {
        StationContent(
            detail: kyoto, lines: lines, fact: TownFact(town: town), history: HistorySample.kyoto, places: []
        )
    }

    static var exploring: StationContent {
        StationContent(
            detail: kyoto, lines: lines, fact: nil, history: HistorySample.kyoto, places: ExploreSample.kyoto
        )
    }

    static let selection = MapSelection(detail: kyoto, fact: TownFact(town: town))
    static let nearby = MapSelection(detail: kyoto, fact: nil, hasPlaces: true)
    static let longName = sheet(
        LocalizedText(japanese: "上越国際スキー場前駅", english: "Jōetsu International Skiing Ground Station"),
        lines: ["上越線"]
    )
    static let tallest = sheet(
        LocalizedText(japanese: "京都鉄道博物館", english: "Railway Museum"),
        lines: ["横須賀・総武快速線・湘南新宿・東北新幹線", "中央・総武線各駅停車・東海道・山陽新幹線"], hasPlaces: true
    )
    static let manyLines = sheet(
        LocalizedText(japanese: "東京駅", english: "Tokyo Station"),
        lines: [
            "京葉線", "東海道線", "宇都宮線", "横須賀・総武快速線", "中央線快速", "京浜東北線", "山手線", "東海道新幹線",
            "東北新幹線", "上越新幹線", "北陸新幹線",
        ],
        hasPlaces: true
    )
    static let trip = StationTrip(distance: .meters(420), walkMinutes: 7)

    static func sheet(_ name: LocalizedText, lines: [String], hasPlaces: Bool = false) -> MapSelection {
        let stops = lines.map { title in
            let name = LocalizedText(japanese: title, english: title)
            return StationLine(line: line(title, name, "0072BC", (name, name)), code: nil)
        }
        return MapSelection(
            detail: StationDetail(
                summary: summary("sample", name.japanese, name.english),
                prefecture: nil, opened: nil, buildingYear: nil, about: nil, codes: [], operators: [],
                lines: stops, otherLines: [], photos: []
            ),
            fact: nil, hasPlaces: hasPlaces
        )
    }
}

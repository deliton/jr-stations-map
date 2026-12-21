import Foundation

enum PreviewData {
    static let library = store(in: .main)

    static func store(in bundle: Bundle) -> any StationStore {
        guard let library = try? StationLibrary.bundled(in: bundle) else { return MissingStore() }
        return library
    }

    static func recentDefaults() -> UserDefaults {
        let defaults = UserDefaults()
        defaults.set(["Fushimi Inari", "Arashiyama", "Nara Line"], forKey: RecentSearchStore.key)
        return defaults
    }

    static let dataset = DatasetInfo(
        schemaVersion: 4,
        fetchedOn: "2026-12-21",
        attribution: "Station data: Wikidata contributors, CC0 1.0. Places: Wikidata contributors, CC0 1.0. "
            + "Photos: Wikimedia Commons, author and license shown with each photo. "
            + "Line shapes: 「国土数値情報（鉄道データ）」（国土交通省）, CC BY 4.0, processed.",
        stationCount: 4593,
        placeCount: 6016
    )

    static let kyotoSummary = StationSummary(
        id: "Q801046",
        name: LocalizedText(japanese: "京都駅", english: "Kyōto Station"),
        reading: "きょうとえき",
        coordinate: Coordinate(latitude: 34.985556, longitude: 135.758611),
        city: LocalizedText(japanese: "京都市下京区", english: "Shimogyō-ku, Kyoto")
    )

    static let naraLineSummary = LineSummary(
        id: "Q1157044-jr-west",
        name: LocalizedText(japanese: "奈良線", english: "Nara Line"),
        colorHex: "B67C2B",
        kind: .conventional,
        operatorName: LocalizedText(japanese: "西日本旅客鉄道", english: "JR West"),
        towardStart: LocalizedText(japanese: "京都", english: "Kyōto"),
        towardEnd: LocalizedText(japanese: "奈良", english: "Nara"),
        isPopularName: false,
        officialName: "奈良線"
    )

    static let kyoto = StationDetail(
        summary: kyotoSummary,
        prefecture: LocalizedText(japanese: "京都府", english: "Kyoto Prefecture"),
        opened: "1877-02-05",
        buildingYear: nil,
        about: nil,
        codes: ["JR-A31", "JR-D01"],
        operators: [
            StationOperator(id: "jr-central", name: LocalizedText(japanese: "東海旅客鉄道", english: "JR Central")),
            StationOperator(id: "jr-west", name: LocalizedText(japanese: "西日本旅客鉄道", english: "JR West")),
        ],
        lines: [StationLine(line: naraLineSummary, code: "JR-D01")],
        otherLines: [],
        photos: []
    )

    static let naraLine = LineProfile(
        line: naraLineSummary,
        stops: [
            LineStop(station: kyotoSummary, sequence: 1, code: "JR-D01"),
            LineStop(
                station: StationSummary(
                    id: "Q1043787",
                    name: LocalizedText(japanese: "東福寺駅", english: "Tōfukuji Station"),
                    reading: "とうふくじえき",
                    coordinate: Coordinate(latitude: 34.98, longitude: 135.77),
                    city: nil
                ),
                sequence: 2,
                code: "JR-D02"
            ),
        ]
    )
}

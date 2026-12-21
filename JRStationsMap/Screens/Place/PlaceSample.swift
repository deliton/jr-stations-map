import Foundation

enum PlaceSample {
    static func photo(_ index: Int, _ caption: LocalizedText?) -> Photo {
        Photo(
            id: "Toji-\(index).jpg",
            caption: caption,
            url: URL(filePath: "/dev/null/toji-\(index).jpg"),
            largeURL: nil,
            width: 960,
            height: 720,
            author: "Wikimedia Commons user \((index + 1) / 2)",
            license: "CC BY-SA 4.0",
            sourceURL: nil
        )
    }

    static let photos = [
        photo(1, LocalizedText(japanese: "五重塔", english: "Five-story pagoda")),
        photo(2, LocalizedText(japanese: "金堂", english: "Kondō")),
        photo(3, LocalizedText(japanese: "講堂", english: "Kōdō")),
        photo(4, nil),
        photo(5, LocalizedText(japanese: "弘法市", english: "Market day")),
    ]

    static let history = LocalizedText(
        japanese: "東寺は796年、平安京の羅城門の東に官寺として創建された。\n\n"
            + "823年に嵯峨天皇が空海に与え、真言宗の根本道場となった。\n\n"
            + "五重塔は1644年に徳川家光の寄進で再建され、高さ約55mは木造の塔として日本一である。",
        english: "Tō-ji was founded in 796 as a state temple east of Rajōmon, the southern gate of Heian-kyō.\n\n"
            + "In 823 Emperor Saga entrusted it to Kūkai, and it became the center of Shingon Buddhism.\n\n"
            + "The five-story pagoda was rebuilt in 1644 with funds from Tokugawa Iemitsu. "
            + "At about 55 m it is the tallest wooden pagoda in Japan."
    )

    static let source = TextSource(
        id: "S1",
        title: "東寺",
        url: URL(string: "https://ja.wikipedia.org/wiki/%E6%9D%B1%E5%AF%BA"),
        historyURL: nil,
        license: "CC BY-SA 4.0",
        licenseURL: URL(string: "https://creativecommons.org/licenses/by-sa/4.0/"),
        notice: LocalizedText(
            japanese: "ウィキペディア日本語版の記事をもとに要約しています。",
            english: "Summarized from the Japanese Wikipedia article."
        )
    )

    static let place = PlaceDetail(
        id: "Q1046403",
        category: "temple",
        name: LocalizedText(japanese: "東寺", english: "Tō-ji"),
        formalName: "教王護国寺",
        city: LocalizedText(japanese: "京都市南区", english: "Minami-ku, Kyoto"),
        coordinate: Coordinate(latitude: 34.9806, longitude: 135.7478),
        founded: "796",
        heightMeters: 54.8,
        heritage: "world_heritage",
        summary: LocalizedText(japanese: "京都市南区にある仏教寺院", english: "Buddhist temple in Kyoto"),
        history: history,
        notes: LocalizedText(
            japanese: "毎月21日、空海の命日にちなむ弘法市が開かれる。",
            english: "Kōbō-ichi flea market on the 21st of every month, marking the day of Kūkai’s death."
        ),
        website: URL(string: "https://toji.or.jp/"),
        dataSource: "wikidata",
        photos: photos,
        stations: [PlaceStation(station: StationSample.kyotoSummary, walkMinutes: 15)],
        sources: [source]
    )

    static let toji = PlaceContent(
        place: place,
        stations: [
            PlaceStationItem(
                link: PlaceStation(station: StationSample.kyotoSummary, walkMinutes: 15),
                lines: [StationSample.kyotoLine, StationSample.naraLine])
        ]
    )

    static let bare = PlaceContent(
        place: PlaceDetail(
            id: "Q1",
            category: "food",
            name: LocalizedText(japanese: "京都拉麺小路", english: "Kyoto Ramen Kōji"),
            formalName: nil,
            city: nil,
            coordinate: Coordinate(latitude: 34.9858, longitude: 135.7588),
            founded: nil,
            heightMeters: nil,
            heritage: nil,
            summary: nil,
            history: nil,
            notes: nil,
            website: nil,
            dataSource: "openstreetmap"
        ),
        stations: []
    )
}

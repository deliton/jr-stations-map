enum DataSource: CaseIterable {
    case stations
    case places
    case openStreetMap
    case photos
    case texts
    case lineShapes
    case municipalities

    var credit: KeyValue {
        KeyValue(key: subject, value: source)
    }

    private var subject: LocalizedText {
        switch self {
        case .stations: LocalizedText(japanese: "駅のデータ", english: "Station data")
        case .places: LocalizedText(japanese: "場所のデータ", english: "Places")
        case .openStreetMap: LocalizedText(japanese: "場所のデータ（OSM）", english: "Places marked OpenStreetMap")
        case .photos: LocalizedText(japanese: "写真", english: "Photos")
        case .texts: LocalizedText(japanese: "駅と町の文章", english: "Station and town texts")
        case .lineShapes: LocalizedText(japanese: "路線の形", english: "Line shapes")
        case .municipalities: LocalizedText(japanese: "都道府県と市区町村", english: "Prefectures and cities")
        }
    }

    private var source: LocalizedText {
        switch self {
        case .stations, .places:
            LocalizedText(japanese: "ウィキデータの投稿者、CC0 1.0", english: "Wikidata contributors, CC0 1.0")
        case .openStreetMap:
            LocalizedText(
                japanese: "© OpenStreetMap contributors、ODbL 1.0、https://www.openstreetmap.org/copyright",
                english: "© OpenStreetMap contributors, ODbL 1.0, https://www.openstreetmap.org/copyright"
            )
        case .photos:
            LocalizedText(
                japanese: "ウィキメディア・コモンズ。作者とライセンスは各画面の「出典」にあります",
                english: "Wikimedia Commons, author and license in the Credits of each screen"
            )
        case .texts:
            LocalizedText(
                japanese: "日本語版ウィキペディアの記事の要約、CC BY-SA 4.0。記事名は各画面の「出典」にあります",
                english: "Summaries of Japanese Wikipedia articles, translated, CC BY-SA 4.0, articles named in the "
                    + "Credits of each screen"
            )
        case .lineShapes: Self.landInformation("鉄道データ")
        case .municipalities: Self.landInformation("行政区域データ")
        }
    }

    private static func landInformation(_ data: String) -> LocalizedText {
        let name = "「国土数値情報（\(data)）」（国土交通省）"
        return LocalizedText(japanese: "\(name)を加工、CC BY 4.0", english: "\(name), CC BY 4.0, processed")
    }
}

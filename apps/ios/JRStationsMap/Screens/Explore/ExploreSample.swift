import SwiftUI

enum ExploreSample {
    struct Entry {
        let id: String
        let category: String
        let japanese: String
        let english: String?
        let meters: Int
        let walk: Int
    }

    static func place(_ entry: Entry, stops: Int? = nil, via: LocalizedText? = nil, ferry: Int? = nil) -> PlaceSummary {
        PlaceSummary(
            id: entry.id,
            category: entry.category,
            name: LocalizedText(japanese: entry.japanese, translation: entry.english),
            coordinate: Coordinate(latitude: 34.9858, longitude: 135.7588),
            meters: entry.meters,
            walkMinutes: entry.walk,
            stops: stops,
            via: via,
            ferryMinutes: ferry
        )
    }

    static let walking = [
        Entry(id: "Q1201304", category: "view", japanese: "京都タワー", english: "Kyoto Tower", meters: 222, walk: 4),
        Entry(
            id: "osm:node/5504886325", category: "food", japanese: "Kyoto Tower-sando food hall", english: nil,
            meters: 235, walk: 4
        ),
        Entry(
            id: "Q910281", category: "temple", japanese: "東本願寺", english: "Higashi Hongan-ji Temple", meters: 585,
            walk: 9
        ),
        Entry(id: "Q795048", category: "garden", japanese: "渉成園", english: "Shōsei Garden", meters: 774, walk: 12),
        Entry(
            id: "Q11392320", category: "shrine", japanese: "六孫王神社", english: "Rokusonnō Shrine", meters: 1250,
            walk: 19
        ),
        Entry(
            id: "Q147286", category: "museum", japanese: "京都国立博物館", english: "Kyoto National Museum",
            meters: 1413, walk: 22
        ),
    ]

    static let tofukuji = Entry(
        id: "Q2166743", category: "temple", japanese: "東福寺", english: "Tōfuku-ji Temple", meters: 690, walk: 11
    )
    static let fushimiInari = Entry(
        id: "Q714828", category: "shrine", japanese: "伏見稲荷大社", english: "Fushimi Inari-taisha", meters: 235,
        walk: 4
    )

    static var kyoto: [PlaceSummary] {
        walking.map { place($0) } + [
            place(tofukuji, stops: 1, via: LocalizedText(japanese: "東福寺駅", english: "Tōfukuji Station")),
            place(fushimiInari, stops: 2, via: LocalizedText(japanese: "稲荷駅", english: "Inari Station")),
        ]
    }

    static let matsuzaki = [
        Entry(id: "Q11528535", category: "onsen", japanese: "東郷温泉", english: "Tōgō Onsen", meters: 308, walk: 5),
        Entry(id: "Q5375437", category: "leisure", japanese: "燕趙園", english: "Enchō-en", meters: 876, walk: 14),
        Entry(
            id: "Q126123721", category: "roadside", japanese: "道の駅燕趙園", english: "Roadside station Enchō-en",
            meters: 968, walk: 15
        ),
        Entry(id: "Q3070802", category: "nature", japanese: "東郷池", english: "Lake Tōgō", meters: 1121, walk: 17),
    ]

    static var outings: [PlaceSummary] {
        matsuzaki.map { place($0) }
    }

    static let miyajima = [
        Entry(
            id: "Q191763", category: "shrine", japanese: "厳島神社", english: "Itsukushima Shrine", meters: 2398, walk: 0
        ),
        Entry(
            id: "Q6764196", category: "leisure", japanese: "宮島水族館", english: "Miyajima Public Aquarium",
            meters: 2745, walk: 0
        ),
    ]

    static var byFerry: [PlaceSummary] {
        miyajima.map { place($0, ferry: 10) }
    }

    static var oneCategory: [PlaceSummary] {
        walking.filter { $0.category == "view" }.map { place($0) }
    }
}

struct ExplorePreview: View {
    var places = ExploreSample.kyoto
    var filter = PlaceFilter.all
    let onOpen: (Route) -> Void

    var body: some View {
        ScrollView {
            ExploreSection(places: places, filter: filter, onOpen: onOpen)
                .padding(Space.pt16)
        }
        .background(Color(.bgPage))
    }
}

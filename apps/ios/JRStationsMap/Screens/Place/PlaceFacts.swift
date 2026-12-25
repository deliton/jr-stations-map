import SwiftUI

enum PlaceFacts {
    static let categories: [String: LocalizedText] = [
        "temple": LocalizedText(japanese: "寺院", english: "Temple"),
        "shrine": LocalizedText(japanese: "神社", english: "Shrine"),
        "museum": LocalizedText(japanese: "博物館", english: "Museum"),
        "castle": LocalizedText(japanese: "城", english: "Castle"),
        "food": LocalizedText(japanese: "グルメ", english: "Food"),
        "view": LocalizedText(japanese: "展望", english: "Viewpoint"),
        "garden": LocalizedText(japanese: "庭園", english: "Garden"),
        "park": LocalizedText(japanese: "公園", english: "Park"),
        "nature": LocalizedText(japanese: "自然", english: "Nature"),
        "onsen": LocalizedText(japanese: "温泉", english: "Onsen"),
        "leisure": LocalizedText(japanese: "レジャー", english: "Leisure"),
        "roadside": LocalizedText(japanese: "道の駅", english: "Roadside station"),
        "historic": LocalizedText(japanese: "史跡", english: "Historic site"),
    ]

    static func category(_ data: String) -> LocalizedText {
        categories[data] ?? LocalizedText(japanese: "スポット", english: "Place")
    }

    static func heritage(_ data: String?) -> LocalizedText? {
        switch data {
        case "world_heritage": LocalizedText(japanese: "ユネスコ世界遺産", english: "UNESCO World Heritage")
        case "national_treasure": LocalizedText(japanese: "国宝", english: "National Treasure")
        default: nil
        }
    }

    static func eyebrow(for place: PlaceDetail) -> LocalizedText {
        joined([category(place.category)] + [heritage(place.heritage)].compactMap { $0 })
    }

    static func subtitle(for place: PlaceDetail) -> LocalizedText? {
        let formal = place.formalName.map {
            LocalizedText(japanese: "正式名称は\($0)", english: "Formally \($0)")
        }
        let parts = [formal, place.city].compactMap { $0 }
        return parts.isEmpty ? nil : joined(parts)
    }

    static func joined(_ parts: [LocalizedText]) -> LocalizedText {
        LocalizedText(
            japanese: parts.map(\.japanese).joined(separator: " · "),
            english: parts.map(\.english).joined(separator: " · ")
        )
    }

    static func foundedLabel(_ category: String) -> LocalizedStringKey {
        switch category {
        case "castle": "築城"
        case "museum": "開館"
        case "view", "roadside", "onsen": "開業"
        case "park", "leisure": "開園"
        case "historic": "建築"
        case "food": "創業"
        default: "創建"
        }
    }

    static func stats(for content: PlaceContent) -> [Stat] {
        let place = content.place
        var stats: [Stat] = []
        if let year = place.founded.flatMap({ Int($0) }) {
            stats.append(Stat(id: "founded", label: foundedLabel(place.category), value: .year(YearSpan(start: year))))
        }
        if let height = place.heightMeters {
            stats.append(Stat(id: "height", label: "高さ", value: .distance(.meters(height))))
        }
        if let nearest = content.stations.first?.link {
            stats.append(trip(from: nearest))
        }
        return stats
    }

    static func trip(from link: PlaceStation) -> Stat {
        if let minutes = link.ferryMinutes {
            return Stat(id: "ferry", label: "駅からフェリー", value: .distance(.walk(minutes: minutes)))
        }
        return Stat(id: "walk", label: "駅から徒歩", value: .distance(.walk(minutes: link.walkMinutes)))
    }

    static func approach(_ link: PlaceStation, lines: LocalizedText) -> LocalizedText {
        if let minutes = link.ferryMinutes {
            return LocalizedText(
                japanese: "\(lines.japanese) · フェリー\(minutes)分",
                english: "\(lines.english) · \(minutes) min by ferry"
            )
        }
        return LocalizedText(
            japanese: "\(lines.japanese) · 徒歩\(link.walkMinutes)分",
            english: "\(lines.english) · \(link.walkMinutes) min walk"
        )
    }

    static func paragraphs(of text: LocalizedText) -> [LocalizedText] {
        let japanese = split(text.japanese)
        let english = split(text.english)
        guard japanese.count == english.count else { return [text] }
        return zip(japanese, english).map { LocalizedText(japanese: $0, english: $1) }
    }

    static func split(_ text: String) -> [String] {
        text.components(separatedBy: "\n\n")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    static func goodToKnow(for content: PlaceContent) -> [KeyValue] {
        var rows: [KeyValue] = []
        if let notes = content.place.notes {
            rows.append(KeyValue(key: LocalizedText(japanese: "メモ", english: "Note"), value: notes))
        }
        if let nearest = content.stations.first?.link {
            rows.append(
                KeyValue(key: LocalizedText(japanese: "アクセス", english: "Getting there"), value: access(nearest)))
        }
        return rows
    }

    static func access(_ link: PlaceStation) -> LocalizedText {
        let name = link.station.name
        if let minutes = link.ferryMinutes {
            return LocalizedText(
                japanese: "\(name.japanese)近くの桟橋からフェリーで約\(minutes)分。",
                english: "About \(minutes) min by ferry from the pier near \(name.english)."
            )
        }
        return LocalizedText(
            japanese: "\(name.japanese)から徒歩約\(link.walkMinutes)分。",
            english: "About \(link.walkMinutes) min walk from \(name.english)."
        )
    }

    static func mapsURL(for place: PlaceDetail) -> URL? {
        var components = URLComponents(string: "https://www.google.com/maps/search/")
        components?.queryItems = [
            URLQueryItem(name: "api", value: "1"),
            URLQueryItem(name: "query", value: "\(place.coordinate.latitude),\(place.coordinate.longitude)"),
        ]
        return components?.url
    }

    static func lineSummary(_ lines: [LineSummary]) -> LocalizedText {
        guard !lines.isEmpty else { return LocalizedText(japanese: "JR", english: "JR") }
        let names = lines.prefix(2).map(\.name)
        let more = lines.count > 2 ? LocalizedText(japanese: "ほか", english: "and more") : nil
        let japanese = names.map(\.japanese).joined(separator: "・") + (more?.japanese ?? "")
        let english = (names.map(\.english) + (more.map { [$0.english] } ?? [])).joined(separator: ", ")
        return LocalizedText(japanese: japanese, english: english)
    }
}

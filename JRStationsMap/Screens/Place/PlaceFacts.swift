import SwiftUI

enum PlaceFacts {
    static func category(_ data: String) -> LocalizedText {
        switch data {
        case "temple": LocalizedText(japanese: "寺院", english: "Temple")
        case "shrine": LocalizedText(japanese: "神社", english: "Shrine")
        case "museum": LocalizedText(japanese: "博物館", english: "Museum")
        case "castle": LocalizedText(japanese: "城", english: "Castle")
        case "food": LocalizedText(japanese: "グルメ", english: "Food")
        case "view": LocalizedText(japanese: "展望", english: "Viewpoint")
        case "garden": LocalizedText(japanese: "庭園", english: "Garden")
        default: LocalizedText(japanese: "スポット", english: "Place")
        }
    }

    static func heritage(_ data: String?) -> LocalizedText? {
        switch data {
        case "world_heritage": LocalizedText(japanese: "ユネスコ世界遺産", english: "UNESCO World Heritage")
        case "national_treasure": LocalizedText(japanese: "国宝", english: "National Treasure")
        default: nil
        }
    }

    static func eyebrow(for place: PlaceDetail) -> LocalizedText {
        joined([category(place.category), heritage(place.heritage)]) ?? category(place.category)
    }

    static func subtitle(for place: PlaceDetail) -> LocalizedText? {
        let formal = place.formalName.map {
            LocalizedText(japanese: "正式名称は\($0)", english: "Formally \($0)")
        }
        return joined([formal, place.city])
    }

    static func joined(_ parts: [LocalizedText?]) -> LocalizedText? {
        let present = parts.compactMap { $0 }
        guard !present.isEmpty else { return nil }
        return LocalizedText(
            japanese: present.map(\.japanese).joined(separator: " · "),
            english: present.map(\.english).joined(separator: " · ")
        )
    }

    static func foundedLabel(_ category: String) -> LocalizedStringKey {
        switch category {
        case "castle": "築城"
        case "museum": "開館"
        case "view": "開業"
        case "food": "創業"
        default: "創建"
        }
    }

    static func stats(for content: PlaceContent, locale: Locale) -> [Stat] {
        let place = content.place
        var stats: [Stat] = []
        if let year = place.founded.flatMap({ Int($0) }) {
            stats.append(Stat(id: "founded", label: foundedLabel(place.category), value: .year(YearSpan(start: year))))
        }
        if let height = place.heightMeters {
            stats.append(Stat(id: "height", label: "高さ", value: .distance(.meters(height))))
        }
        if let nearest = content.stations.first?.link {
            let name = nearest.station.name.resolved(for: locale)
            stats.append(Stat(id: "walk", label: "\(name)から", value: .distance(.walk(minutes: nearest.walkMinutes))))
        }
        return stats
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

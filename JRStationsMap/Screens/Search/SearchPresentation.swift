import SwiftUI

enum SearchMeta {
    static let shownLines = 3

    static func lines(_ lines: [LineSummary]) -> LocalizedText? {
        guard !lines.isEmpty else { return nil }
        let names = lines.prefix(shownLines).map(\.name)
        let rest = lines.count - shownLines
        let more = rest > 0 ? LocalizedText(japanese: "ほか\(rest)路線", english: "\(rest) more") : nil
        let parts = names + [more].compactMap { $0 }
        return LocalizedText(
            japanese: parts.map(\.japanese).joined(separator: " · "),
            english: parts.map(\.english).joined(separator: " · ")
        )
    }

    static func credits(for results: SearchResults) -> ScreenCredits {
        ScreenCredits(openStreetMap: results.places.contains { $0.id.hasPrefix(ScreenCredits.openStreetMapPrefix) })
    }

    static func chips(_ lines: [LineSummary]) -> [RailLine] {
        var seen = Set<String>()
        return lines.map { RailLine($0) }.filter { seen.insert($0.id).inserted }
    }

    static func category(_ data: String) -> LocalizedText {
        switch data {
        case "view": LocalizedText(japanese: "展望", english: "View")
        case "food": LocalizedText(japanese: "グルメ", english: "Food")
        case "museum": LocalizedText(japanese: "博物館", english: "Museum")
        case "shrine": LocalizedText(japanese: "神社", english: "Shrine")
        case "castle": LocalizedText(japanese: "城", english: "Castle")
        case "garden": LocalizedText(japanese: "庭園", english: "Garden")
        default: LocalizedText(japanese: "寺院", english: "Temple")
        }
    }

    static func place(_ hit: PlaceSearchHit) -> LocalizedText {
        let kind = category(hit.category)
        guard let city = hit.city else { return kind }
        return LocalizedText(
            japanese: "\(kind.japanese) · \(city.japanese)",
            english: "\(kind.english) · \(city.english)"
        )
    }
}

extension SearchResult {
    init(station: StationSummary, lines: [LineSummary] = [], from fix: UserFix? = nil) {
        self.init(
            name: station.name,
            meta: SearchMeta.lines(lines) ?? station.city ?? LocalizedText(japanese: "JRの駅", english: "JR station"),
            tile: .station,
            lines: SearchMeta.chips(lines),
            trailing: TravelDistance.from(fix, to: station.coordinate),
            route: .station(station.id)
        )
    }

    init(line: LineSummary) {
        self.init(name: line.name, meta: line.direction, tile: .line(RailLine(line)), route: .line(line.id))
    }

    init(place: PlaceSearchHit, from fix: UserFix? = nil) {
        let kind = PlaceKind(place.category)
        self.init(
            name: place.name,
            meta: SearchMeta.place(place),
            tile: .place(kind.icon, layer: kind.layer),
            trailing: TravelDistance.from(fix, to: place.coordinate),
            route: .place(place.id)
        )
    }
}

extension SearchGroup {
    static func groups(for results: SearchResults, from fix: UserFix? = nil) -> [SearchGroup] {
        let stations = results.stations.map {
            SearchResult(station: $0, lines: results.stationLines[$0.id] ?? [], from: fix)
        }
        let places = results.places.map { SearchResult(place: $0, from: fix) }
        return [
            SearchGroup(id: "stations", title: "駅", results: stations),
            SearchGroup(id: "lines", title: "路線", results: results.lines.map(SearchResult.init(line:))),
            SearchGroup(id: "places", title: "スポット", results: places),
        ]
        .filter { !$0.results.isEmpty }
    }
}

enum SearchSample {
    static let kyoto: SearchResults = {
        var results = SearchResults(
            query: "Kyo",
            stations: [PreviewData.kyotoSummary],
            lines: [LineSample.kyotoLine],
            places: [
                PlaceSearchHit(
                    id: "Q1201304", category: "view",
                    name: LocalizedText(japanese: "京都タワー", english: "Kyoto Tower"),
                    city: LocalizedText(japanese: "京都市下京区", english: "Shimogyō-ku, Kyoto"),
                    coordinate: Coordinate(latitude: 34.98750, longitude: 135.75944)
                )
            ]
        )
        results.stationLines = [
            PreviewData.kyotoSummary.id: [
                LineSample.kyotoLine, LineSample.biwakoLine, LineSample.naraLine, LineSample.tokaidoLine,
            ]
        ]
        return results
    }()

    static let nearKyoto = UserFix(coordinate: Coordinate(latitude: 34.9893, longitude: 135.7586), accuracyMeters: 10)
}

#Preview("Search · Results") {
    ScrollView {
        SearchResultsList(query: "Kyo", groups: SearchGroup.groups(for: SearchSample.kyoto)) { _ in }
    }
    .background(Color(.surface))
}

#Preview("Search · Results with distance") {
    ScrollView {
        SearchResultsList(
            query: "Kyo", groups: SearchGroup.groups(for: SearchSample.kyoto, from: SearchSample.nearKyoto)
        ) { _ in }
    }
    .background(Color(.surface))
}

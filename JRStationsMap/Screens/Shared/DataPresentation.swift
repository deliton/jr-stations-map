import SwiftUI

struct PlaceKind {
    let category: PlaceCategory
    let icon: ImageResource
    let layer: PinLayer

    init(_ data: String) {
        switch data {
        case "view": self.init(category: .view, icon: .tower, layer: .sights)
        case "food": self.init(category: .food, icon: .ramen, layer: .sights)
        case "museum": self.init(category: .museum, icon: .museum, layer: .sights)
        case "shrine": self.init(category: .shrine, icon: .toriiAlt, layer: .history)
        case "castle": self.init(category: .castle, icon: .pagoda, layer: .history)
        case "garden": self.init(category: .garden, icon: .pagoda, layer: .history)
        default: self.init(category: .temple, icon: .temple, layer: .history)
        }
    }

    private init(category: PlaceCategory, icon: ImageResource, layer: PinLayer) {
        self.category = category
        self.icon = icon
        self.layer = layer
    }
}

extension RailLine {
    init(_ line: LineSummary) {
        self.init(name: line.name, color: LineColor.color(line.colorHex), isShinkansen: line.kind == .shinkansen)
    }
}

extension LineSummary {
    var direction: LocalizedText {
        guard let start = towardStart, let end = towardEnd else { return operatorName }
        return LocalizedText(
            japanese: "\(start.japanese) → \(end.japanese)",
            english: "\(start.english) → \(end.english)"
        )
    }
}

extension SearchResult {
    init(station: StationSummary) {
        self.init(
            name: station.name,
            meta: station.city ?? LocalizedText(japanese: "JRの駅", english: "JR station"),
            tile: .station,
            route: .station(station.id)
        )
    }

    init(line: LineSummary) {
        self.init(name: line.name, meta: line.direction, tile: .line(RailLine(line)), route: .line(line.id))
    }

    init(place: PlaceSearchHit) {
        let kind = PlaceKind(place.category)
        self.init(
            name: place.name,
            meta: place.city ?? place.name,
            tile: .place(kind.icon, layer: kind.layer),
            route: .place(place.id)
        )
    }
}

extension SearchGroup {
    static func groups(for results: SearchResults) -> [SearchGroup] {
        [
            SearchGroup(id: "stations", title: "駅", results: results.stations.map(SearchResult.init(station:))),
            SearchGroup(id: "lines", title: "路線", results: results.lines.map(SearchResult.init(line:))),
            SearchGroup(id: "places", title: "スポット", results: results.places.map(SearchResult.init(place:))),
        ]
        .filter { !$0.results.isEmpty }
    }
}

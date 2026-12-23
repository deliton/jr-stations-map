import SwiftUI

struct PlaceKind {
    let category: PlaceCategory
    let icon: ImageResource
    let layer: PinLayer

    static let history: [String: PlaceKind] = [
        "temple": PlaceKind(category: .temple, icon: .temple, layer: .history),
        "shrine": PlaceKind(category: .shrine, icon: .toriiAlt, layer: .history),
        "castle": PlaceKind(category: .castle, icon: .pagoda, layer: .history),
        "garden": PlaceKind(category: .garden, icon: .pagoda, layer: .history),
        "historic": PlaceKind(category: .historic, icon: .pagoda, layer: .history),
    ]

    static let sights: [String: PlaceKind] = [
        "view": PlaceKind(category: .view, icon: .tower, layer: .sights),
        "food": PlaceKind(category: .food, icon: .ramen, layer: .sights),
        "museum": PlaceKind(category: .museum, icon: .museum, layer: .sights),
        "park": PlaceKind(category: .park, icon: .tree, layer: .sights),
        "nature": PlaceKind(category: .nature, icon: .tree, layer: .sights),
        "onsen": PlaceKind(category: .onsen, icon: .onsen, layer: .sights),
        "leisure": PlaceKind(category: .leisure, icon: .ferrisWheel, layer: .sights),
        "roadside": PlaceKind(category: .roadside, icon: .signpost, layer: .sights),
    ]

    static let sightCategories = sights.keys.sorted()

    init(_ data: String) {
        self = Self.sights[data] ?? Self.history[data] ?? PlaceKind(category: .temple, icon: .temple, layer: .history)
    }

    private init(category: PlaceCategory, icon: ImageResource, layer: PinLayer) {
        self.category = category
        self.icon = icon
        self.layer = layer
    }
}

extension RailLine {
    init(_ line: LineSummary) {
        self.init(name: line.name, hex: line.colorHex, isShinkansen: line.kind == .shinkansen)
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

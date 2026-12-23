import SwiftUI

struct PlaceKind {
    let category: PlaceCategory
    let layer: PinLayer

    static let history: [String: PlaceKind] = [
        "temple": PlaceKind(category: .temple, layer: .history),
        "shrine": PlaceKind(category: .shrine, layer: .history),
        "castle": PlaceKind(category: .castle, layer: .history),
        "garden": PlaceKind(category: .garden, layer: .history),
        "historic": PlaceKind(category: .historic, layer: .history),
    ]

    static let sights: [String: PlaceKind] = [
        "view": PlaceKind(category: .view, layer: .sights),
        "food": PlaceKind(category: .food, layer: .sights),
        "museum": PlaceKind(category: .museum, layer: .sights),
        "park": PlaceKind(category: .park, layer: .sights),
        "nature": PlaceKind(category: .nature, layer: .sights),
        "onsen": PlaceKind(category: .onsen, layer: .sights),
        "leisure": PlaceKind(category: .leisure, layer: .sights),
        "roadside": PlaceKind(category: .roadside, layer: .sights),
    ]

    static let sightCategories = sights.keys.sorted()

    var icon: ImageResource { category.icon }

    init(_ data: String) {
        self = Self.sights[data] ?? Self.history[data] ?? PlaceKind(category: .temple, layer: .history)
    }

    private init(category: PlaceCategory, layer: PinLayer) {
        self.category = category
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

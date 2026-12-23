import SwiftUI

struct PlaceKind {
    let category: PlaceCategory
    let layer: PinLayer

    static let sightCategories = ["view", "food", "museum"]

    var icon: ImageResource { category.icon }

    init(_ data: String) {
        switch data {
        case "view": self.init(category: .view, layer: .sights)
        case "food": self.init(category: .food, layer: .sights)
        case "museum": self.init(category: .museum, layer: .sights)
        case "shrine": self.init(category: .shrine, layer: .history)
        case "castle": self.init(category: .castle, layer: .history)
        case "garden": self.init(category: .garden, layer: .history)
        default: self.init(category: .temple, layer: .history)
        }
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

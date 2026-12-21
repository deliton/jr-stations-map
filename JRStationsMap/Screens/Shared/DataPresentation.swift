import SwiftUI

struct PlaceKind {
    let category: PlaceCategory
    let icon: ImageResource
    let layer: PinLayer

    static let sightCategories = ["view", "food", "museum"]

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

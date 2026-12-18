import SwiftUI

enum JRPlaceCategory: String, CaseIterable, Identifiable {
    case temple
    case view
    case museum
    case food

    var id: String { rawValue }

    var title: String {
        switch self {
        case .temple: "Temple"
        case .view: "View"
        case .museum: "Museum"
        case .food: "Food"
        }
    }

    var pluralTitle: String {
        switch self {
        case .temple: "Temples"
        case .view: "Views"
        case .museum: "Museums"
        case .food: "Food"
        }
    }

    var tint: JRColorToken {
        switch self {
        case .temple: JRPalette.heritage
        case .view: JRPalette.sights
        case .museum: JRColorToken(name: "museum", hex: 0xB04ADB)
        case .food: JRColorToken(name: "food", hex: 0x0FA394)
        }
    }

    var foreground: JRColorToken {
        self == .view ? JRPalette.ink : JRPalette.surface
    }

    var icon: JRIcon {
        switch self {
        case .temple: .torii
        case .view: .eye
        case .museum: .museum
        case .food: .food
        }
    }
}

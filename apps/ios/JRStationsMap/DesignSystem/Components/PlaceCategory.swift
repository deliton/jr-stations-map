import SwiftUI

enum PlaceCategory: CaseIterable {
    case temple
    case shrine
    case castle
    case garden
    case view
    case food
    case museum
    case park
    case nature
    case onsen
    case leisure
    case roadside
    case historic

    static let outings: [PlaceCategory] = [.park, .nature, .onsen, .leisure, .roadside, .historic]

    var title: LocalizedStringKey {
        switch self {
        case .temple: "寺院"
        case .shrine: "神社"
        case .castle: "城"
        case .garden: "庭園"
        case .view: "展望"
        case .food: "グルメ"
        case .museum: "博物館"
        default: outingTitle
        }
    }

    private var outingTitle: LocalizedStringKey {
        switch self {
        case .park: "公園"
        case .nature: "自然"
        case .onsen: "温泉"
        case .leisure: "レジャー"
        case .roadside: "道の駅"
        default: "史跡"
        }
    }

    var icon: ImageResource {
        switch self {
        case .temple: .temple
        case .shrine: .toriiAlt
        case .castle, .garden: .pagoda
        case .view: .tower
        case .food: .ramen
        case .museum: .museum
        default: outingIcon
        }
    }

    private var outingIcon: ImageResource {
        switch self {
        case .onsen: .onsen
        case .leisure: .ferrisWheel
        case .roadside: .signpost
        case .historic: .pagoda
        default: .tree
        }
    }

    var tint: ColorResource {
        switch self {
        case .temple, .shrine, .castle, .garden, .historic: .history
        case .food, .roadside: .categoryFood
        case .museum: .categoryMuseum
        default: .sights
        }
    }
}

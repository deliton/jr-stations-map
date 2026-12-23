import Foundation

enum Route: Hashable, Sendable {
    case station(String)
    case nearby(String)
    case place(String)
    case line(String)
    case credits

    init?(path: String) {
        let parts = path.split(separator: "/", maxSplits: 1).map(String.init)
        switch (parts.first, parts.count) {
        case ("credits", 1): self = .credits
        case ("station", 2): self = .station(parts[1])
        case ("nearby", 2): self = .nearby(parts[1])
        case ("place", 2): self = .place(parts[1])
        case ("line", 2): self = .line(parts[1])
        default: return nil
        }
    }

    var path: String {
        switch self {
        case .station(let id): "station/\(id)"
        case .nearby(let id): "nearby/\(id)"
        case .place(let id): "place/\(id)"
        case .line(let id): "line/\(id)"
        case .credits: "credits"
        }
    }
}

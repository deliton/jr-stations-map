import Foundation

enum Route: Hashable, Sendable {
    case station(String)
    case place(String)
    case line(String)

    init?(path: String) {
        let parts = path.split(separator: "/", maxSplits: 1).map(String.init)
        guard parts.count == 2, !parts[1].isEmpty else { return nil }
        switch parts[0] {
        case "station": self = .station(parts[1])
        case "place": self = .place(parts[1])
        case "line": self = .line(parts[1])
        default: return nil
        }
    }

    var path: String {
        switch self {
        case .station(let id): "station/\(id)"
        case .place(let id): "place/\(id)"
        case .line(let id): "line/\(id)"
        }
    }
}

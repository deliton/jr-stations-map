import Foundation

enum LineKind: Hashable, Sendable {
    case conventional
    case shinkansen

    init(data: String) {
        self = data == "shinkansen" ? .shinkansen : .conventional
    }
}

struct LineSummary: Identifiable, Hashable, Sendable {
    let id: String
    let name: LocalizedText
    let colorHex: String?
    let kind: LineKind
    let operatorName: LocalizedText
    let towardStart: LocalizedText?
    let towardEnd: LocalizedText?
    let isPopularName: Bool
    let officialName: String?
}

struct StationLine: Identifiable, Hashable, Sendable {
    let line: LineSummary
    let code: String?

    var id: String { line.id }
}

struct LineStop: Identifiable, Hashable, Sendable {
    let station: StationSummary
    let sequence: Int
    let code: String?

    var id: String { "\(sequence) \(station.id)" }
}

struct LineProfile: Hashable, Sendable {
    let line: LineSummary
    let stops: [LineStop]
}

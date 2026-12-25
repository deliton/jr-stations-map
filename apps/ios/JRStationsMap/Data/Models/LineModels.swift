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
    var branch: String?
    var coveredBy: String?
    var junction: String?
    var rejoins: String?

    var id: String { "\(sequence) \(station.id)" }
    var leaves: String? { junction ?? branch }
}

struct LineSection: Identifiable, Hashable, Sendable {
    let sequence: Int
    let line: LineSummary
    let start: LocalizedText
    let end: LocalizedText

    var id: Int { sequence }
}

struct LineProfile: Hashable, Sendable {
    let line: LineSummary
    let stops: [LineStop]
    var symbol: String?
    var isPopularName = false
    var sections: [LineSection] = []
    var covering: [LineSummary] = []
    var branchNames: [String: LocalizedText] = [:]
    var shape: [String] = []
    var trace = LineTrace()
}

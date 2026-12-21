import Foundation

struct HistoryEvent: Hashable, Sendable {
    let year: Int
    let text: LocalizedText
    let sourceID: String
}

struct GlossaryEntry: Hashable, Sendable {
    let term: LocalizedText
    let reading: String?
    let explanation: LocalizedText
}

struct TextSource: Hashable, Sendable {
    let id: String
    let title: String
    let url: URL?
    let historyURL: URL?
    let license: String
    let licenseURL: URL?
    let notice: LocalizedText
}

struct TownHistory: Identifiable, Hashable, Sendable {
    let id: String
    let name: LocalizedText
    let events: [HistoryEvent]
    let highlights: [LocalizedText]
    let sources: [TextSource]
}

struct StationHistory: Hashable, Sendable {
    let events: [HistoryEvent]
    let glossary: [GlossaryEntry]
    let sources: [TextSource]
    let town: TownHistory?

    var isEmpty: Bool {
        events.isEmpty && glossary.isEmpty && town == nil
    }
}

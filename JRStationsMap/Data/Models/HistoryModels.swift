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

struct TownHighlight: Hashable, Sendable {
    let title: LocalizedText?
    let text: LocalizedText
    let sourceID: String

    init(title: LocalizedText? = nil, text: LocalizedText, sourceID: String) {
        self.title = title
        self.text = text
        self.sourceID = sourceID
    }
}

struct TownHistory: Identifiable, Hashable, Sendable {
    let id: String
    let name: LocalizedText
    let events: [HistoryEvent]
    let highlights: [TownHighlight]
    let sources: [TextSource]
}

struct StationStory: Hashable, Sendable {
    let title: LocalizedText?
    let intro: LocalizedText?
    let today: LocalizedText?

    init?(title: LocalizedText?, intro: LocalizedText?, today: LocalizedText?) {
        guard title != nil || intro != nil || today != nil else { return nil }
        self.title = title
        self.intro = intro
        self.today = today
    }
}

struct StationHistory: Hashable, Sendable {
    let events: [HistoryEvent]
    let glossary: [GlossaryEntry]
    let sources: [TextSource]
    let town: TownHistory?
    var story: StationStory?

    var isEmpty: Bool {
        events.isEmpty && glossary.isEmpty && town == nil && story == nil
    }
}

import Foundation

struct Curiosity: Identifiable, Hashable {
    let id: Int
    let title: LocalizedText?
    let text: LocalizedText
    let source: TextSource?
}

struct HistoryHeader: Hashable {
    let kicker: LocalizedText
    let title: LocalizedText?
    let intro: LocalizedText?
}

struct HistoryPage: Hashable {
    let header: HistoryHeader?
    let events: [TimelineEvent]
    let today: LocalizedText?
    let sources: [TextSource]
    let glossary: [GlossaryTerm]
    let curiosities: [Curiosity]

    var hasTimeline: Bool { !events.isEmpty || today != nil }

    init(history: StationHistory, station: LocalizedText) {
        let story = history.story
        header = HistoryPage.header(story: story, station: station)
        let town = HistoryPage.townFacts(history.town)
        events = HistoryPage.timeline(station: history.events, town: town.dated)
        today = story?.today
        sources = history.sources
        glossary = history.glossary.map(HistoryPage.term)
        curiosities = town.undated
    }

    static func header(story: StationStory?, station: LocalizedText) -> HistoryHeader? {
        guard let story, story.title != nil || story.intro != nil else { return nil }
        return HistoryHeader(kicker: kicker(for: station), title: story.title, intro: story.intro)
    }

    static func kicker(for station: LocalizedText) -> LocalizedText {
        LocalizedText(japanese: station.japanese + "周辺", english: "Around " + station.english)
    }

    static func timeline(station: [HistoryEvent], town: [TimelineEvent]) -> [TimelineEvent] {
        let own = station.map { TimelineEvent(years: YearSpan(start: $0.year), text: $0.text) }
        return (own + town).enumerated()
            .sorted { ($0.element.years.start, $0.offset) < ($1.element.years.start, $1.offset) }
            .map(\.element)
    }

    static func townFacts(_ town: TownHistory?) -> (dated: [TimelineEvent], undated: [Curiosity]) {
        guard let town else { return ([], []) }
        let source = { (id: String) in town.sources.first { $0.id == id } }
        var dated = town.events.map {
            TimelineEvent(years: YearSpan(start: $0.year), text: $0.text, source: source($0.sourceID))
        }
        var undated: [Curiosity] = []
        for (index, highlight) in town.highlights.enumerated() {
            if let year = leadingYear(highlight.text.japanese) {
                dated.append(
                    TimelineEvent(
                        years: YearSpan(start: year), text: highlight.text, source: source(highlight.sourceID)))
            } else {
                undated.append(
                    Curiosity(
                        id: index, title: highlight.title, text: highlight.text, source: source(highlight.sourceID))
                )
            }
        }
        return (dated, undated)
    }

    static func leadingYear(_ text: String) -> Int? {
        let digits = text.prefix { $0.isASCII && $0.isNumber }
        guard (3...4).contains(digits.count), text.dropFirst(digits.count).first == "年" else { return nil }
        return Int(digits)
    }

    static func term(_ entry: GlossaryEntry) -> GlossaryTerm {
        GlossaryTerm(term: entry.term, definition: entry.explanation)
    }
}

extension Segment {
    static func sections(hasHistory: Bool) -> [Segment] {
        stationSections.filter { hasHistory || $0.id != Segment.history.id }
    }
}

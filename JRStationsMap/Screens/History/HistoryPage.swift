import Foundation

struct Curiosity: Identifiable, Hashable {
    let id: Int
    let title: LocalizedText?
    let text: LocalizedText
}

struct HistoryPage: Hashable {
    let events: [TimelineEvent]
    let today: LocalizedText?
    let glossary: [GlossaryTerm]
    let curiosities: [Curiosity]

    var hasTimeline: Bool { !events.isEmpty || today != nil }

    init(history: StationHistory) {
        let town = HistoryPage.townFacts(history.town)
        events = HistoryPage.timeline(station: history.events, town: town.dated)
        today = history.story?.today
        glossary = history.glossary.map(HistoryPage.term)
        curiosities = town.undated
    }

    func timeline(for locale: Locale, in year: Int = HistoryPage.currentYear) -> HistoryMoments {
        let past = events.filter { $0.years.start <= year }
        let upcoming = events.filter { $0.years.start > year }
        if let today, past.isEmpty || today.isWritten(in: locale) {
            return HistoryMoments(past: past, present: .today(today), upcoming: upcoming)
        }
        return HistoryMoments(
            past: Array(past.dropLast()), present: past.last.map(PresentMoment.latest), upcoming: upcoming
        )
    }

    static var currentYear: Int {
        Calendar(identifier: .gregorian).component(.year, from: .now)
    }

    static func timeline(station: [HistoryEvent], town: [TimelineEvent]) -> [TimelineEvent] {
        let own = station.map { TimelineEvent(years: YearSpan(start: $0.year), text: $0.text) }
        return (own + town).enumerated()
            .sorted { ($0.element.years.start, $0.offset) < ($1.element.years.start, $1.offset) }
            .map(\.element)
    }

    static func sources(of history: StationHistory) -> [TextSource] {
        guard let town = history.town else { return history.sources }
        let cited = Set(town.events.map(\.sourceID) + town.highlights.map(\.sourceID))
        return history.sources + town.sources.filter { cited.contains($0.id) }
    }

    static func townFacts(_ town: TownHistory?) -> (dated: [TimelineEvent], undated: [Curiosity]) {
        guard let town else { return ([], []) }
        var dated = town.events.map { TimelineEvent(years: YearSpan(start: $0.year), text: $0.text) }
        var undated: [Curiosity] = []
        for (index, highlight) in town.highlights.enumerated() {
            if let year = leadingYear(highlight.text.japanese) {
                dated.append(TimelineEvent(years: YearSpan(start: year), text: highlight.text))
            } else {
                undated.append(Curiosity(id: index, title: highlight.title, text: highlight.text))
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

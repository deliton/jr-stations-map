import Foundation

enum PresentMoment: Hashable {
    case today(LocalizedText)
    case latest(TimelineEvent)

    var isNow: Bool {
        if case .today = self { true } else { false }
    }

    var text: LocalizedText {
        switch self {
        case .today(let text): text
        case .latest(let event): event.text
        }
    }
}

struct HistoryMoments: Hashable {
    var past: [TimelineEvent]
    var present: PresentMoment?
    var upcoming: [TimelineEvent] = []

    static let kyoto = HistoryMoments(past: TimelineEvent.kyoto, present: .today(TimelineEvent.kyotoToday))
    static let latest = HistoryMoments(
        past: Array(TimelineEvent.kyoto.prefix(2)),
        present: .latest(TimelineEvent.kyoto[6]),
        upcoming: [
            TimelineEvent(
                years: YearSpan(start: 2031),
                text: LocalizedText(japanese: "新しい改札口が開く予定。", english: "A new ticket gate is planned to open.")
            )
        ]
    )
}

import SwiftUI

struct TimelineEvent: Identifiable, Hashable {
    let year: String
    let text: String

    var id: String { year }

    static let kyoto: [TimelineEvent] = [
        TimelineEvent(
            year: "794", text: "Emperor Kanmu moves the capital to Heian-kyō, laid out on a grid of streets."
        ),
        TimelineEvent(
            year: "796",
            text: "Tō-ji is founded beside the southern gate as one of two state temples guarding the capital."
        ),
        TimelineEvent(year: "1467–1477", text: "The Ōnin War burns large parts of the city."),
        TimelineEvent(
            year: "1591", text: "Nishi Hongan-ji moves to its current site on land granted by Toyotomi Hideyoshi."
        ),
        TimelineEvent(
            year: "1602", text: "Tokugawa Ieyasu splits the Hongan-ji, and Higashi Hongan-ji is founded to the east."
        ),
        TimelineEvent(year: "1877", text: "The railway between Kyoto and Kobe opens, and Kyoto Station with it."),
        TimelineEvent(year: "1964", text: "The Tōkaidō Shinkansen and Kyoto Tower both open."),
        TimelineEvent(
            year: "1994",
            text: "Tō-ji and Nishi Hongan-ji are listed by UNESCO among the Historic Monuments of Ancient Kyoto."
        ),
    ]

    static let kyotoToday =
        "Kyoto Station's current building, designed by Hiroshi Hara, opened in 1997. "
        + "The temples on this timeline are all within walking distance of its gates."
}

enum TimelineEra {
    static let dots: [ColorResource] = [
        .timeline1, .timeline2, .timeline3, .timeline4, .timeline5, .timeline6, .timeline7, .timeline8,
    ]
    static let years: [ColorResource] = [
        .timelineYear1, .timelineYear2, .timelineYear3, .timelineYear4, .timelineYear5, .timelineYear6,
        .timelineYear7, .timelineYear8,
    ]

    static func index(of position: Int, count: Int) -> Int {
        guard count > 1 else { return 0 }
        let last = Double(dots.count - 1)
        return Int((Double(position) / Double(count - 1) * last).rounded())
    }
}

struct TimelineDot: View {
    let color: ColorResource

    var body: some View {
        Circle()
            .fill(Color(color))
            .overlay(Circle().strokeBorder(Color(.surface), lineWidth: 4))
            .frame(width: 18, height: 18)
            .background(Circle().fill(Color(color).opacity(0.25)).padding(-5))
            .accessibilityHidden(true)
    }
}

struct TimelineTrack: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 2, style: .continuous)
            .fill(Color(.surfaceSunken))
            .overlay {
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(fill)
                    .jrShadow(.timeline)
            }
            .accessibilityHidden(true)
    }

    private var fill: LinearGradient {
        LinearGradient(
            stops: [
                Gradient.Stop(color: Color(.timeline1), location: 0),
                Gradient.Stop(color: Color(.timeline3), location: 0.3),
                Gradient.Stop(color: Color(.timelineMid), location: 0.6),
                Gradient.Stop(color: Color(.timeline8), location: 1),
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }
}

struct TimelineEventRow: View {
    let event: TimelineEvent
    let era: Int

    var body: some View {
        HStack(alignment: .top, spacing: Space.pt18) {
            TimelineDot(color: TimelineEra.dots[era])
                .padding(.top, Space.pt3)
            VStack(alignment: .leading, spacing: Space.pt2) {
                Text(event.year)
                    .jrTextStyle(.year)
                    .foregroundStyle(Color(TimelineEra.years[era]))
                Text(event.text)
                    .jrTextStyle(.body)
                    .foregroundStyle(Color(.textBody))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.bottom, Space.pt28)
        .accessibilityElement(children: .combine)
    }
}

struct NowMarker: View {
    let isAnimated: Bool

    var body: some View {
        ZStack {
            PulseHalo(color: .accent, fromScale: 0.8, toScale: 1.7, fromOpacity: 0.5)
                .pulsing(isAnimated)
            Circle()
                .fill(
                    LinearGradient(
                        colors: [Color(.lineKyotoStart), Color(.lineKyotoEnd)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(Circle().strokeBorder(Color(.onColored), lineWidth: 3))
                .overlay {
                    JRIcon(resource: .train, size: Size.iconSM)
                        .foregroundStyle(Color(.onColored))
                }
                .padding(Space.pt2)
                .jrShadow(.now)
        }
        .frame(width: 36, height: 36)
        .accessibilityHidden(true)
    }
}

struct TodayCard: View {
    let text: String
    let onNearby: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.pt10) {
            HStack {
                Text("Today")
                    .jrTextStyle(.titleToday)
                    .foregroundStyle(Color(.onDark))
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
                Text("NOW")
                    .jrTextStyle(.badge)
                    .foregroundStyle(Color(.onColored))
                    .padding(.horizontal, Space.pt10)
                    .frame(height: 24)
                    .background(Color(.accent), in: Capsule())
            }
            Text(text)
                .jrTextStyle(.body)
                .foregroundStyle(Color(.onDarkBody))
                .fixedSize(horizontal: false, vertical: true)
            JRButton(title: "See what's nearby", icon: .map, kind: .small, action: onNearby)
        }
        .padding(Space.pt16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.inkSurface), in: RoundedRectangle(cornerRadius: Radius.pt16, style: .continuous))
    }
}

struct HistoryTimeline: View {
    let events: [TimelineEvent]
    let today: String
    let isAnimated: Bool
    let onNearby: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(events.enumerated()), id: \.element) { index, event in
                TimelineEventRow(event: event, era: TimelineEra.index(of: index, count: events.count))
            }
            HStack(alignment: .top, spacing: Space.pt18) {
                NowMarker(isAnimated: isAnimated)
                    .padding(.leading, -9)
                TodayCard(text: today, onNearby: onNearby)
            }
            .padding(.bottom, Space.pt16)
        }
        .background(alignment: .leading) {
            TimelineTrack()
                .frame(width: 4)
                .padding(.leading, 7)
                .padding(.top, Space.pt6)
                .padding(.bottom, Space.pt40)
        }
        .padding(.top, Space.pt24)
        .padding(.horizontal, Space.pt18)
        .padding(.bottom, Space.pt8)
        .background(Color(.surface), in: RoundedRectangle(cornerRadius: Radius.pt18, style: .continuous))
    }
}

#Preview("Timeline · Kyoto", traits: .sizeThatFitsLayout) {
    PreviewPair {
        HistoryTimeline(events: TimelineEvent.kyoto, today: TimelineEvent.kyotoToday, isAnimated: false) {}
    }
}

#Preview("Timeline · Three events", traits: .sizeThatFitsLayout) {
    PreviewPair {
        HistoryTimeline(
            events: Array(TimelineEvent.kyoto.prefix(3)), today: TimelineEvent.kyotoToday, isAnimated: false
        ) {}
    }
}

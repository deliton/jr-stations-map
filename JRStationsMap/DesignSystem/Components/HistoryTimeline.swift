import SwiftUI

struct TimelineEvent: Hashable {
    let years: YearSpan
    let text: LocalizedText
    var source: TextSource?

    static let kyoto: [TimelineEvent] = [
        TimelineEvent(
            years: YearSpan(start: 794),
            text: LocalizedText(
                japanese: "桓武天皇が平安京に都を移す。都は碁盤の目のような街路で区切られた。",
                english: "Emperor Kanmu moves the capital to Heian-kyō, laid out on a grid of streets."
            )
        ),
        TimelineEvent(
            years: YearSpan(start: 796),
            text: LocalizedText(
                japanese: "都を守る二つの官寺の一つとして、南の正門のそばに東寺が創建される。",
                english: "Tō-ji is founded beside the southern gate as one of two state temples guarding the capital."
            )
        ),
        TimelineEvent(
            years: YearSpan(start: 1467, end: 1477),
            text: LocalizedText(japanese: "応仁の乱で市街の大部分が焼ける。", english: "The Ōnin War burns large parts of the city.")
        ),
        TimelineEvent(
            years: YearSpan(start: 1591),
            text: LocalizedText(
                japanese: "豊臣秀吉から与えられた土地に、西本願寺が現在の場所へ移る。",
                english: "Nishi Hongan-ji moves to its current site on land granted by Toyotomi Hideyoshi."
            )
        ),
        TimelineEvent(
            years: YearSpan(start: 1602),
            text: LocalizedText(
                japanese: "徳川家康が本願寺を東西に分け、東側に東本願寺が開かれる。",
                english: "Tokugawa Ieyasu splits the Hongan-ji, and Higashi Hongan-ji is founded to the east."
            )
        ),
        TimelineEvent(
            years: YearSpan(start: 1877),
            text: LocalizedText(
                japanese: "京都・神戸間の鉄道が開通し、京都駅が開業する。",
                english: "The railway between Kyoto and Kobe opens, and Kyoto Station with it."
            )
        ),
        TimelineEvent(
            years: YearSpan(start: 1964),
            text: LocalizedText(
                japanese: "東海道新幹線が開業し、京都タワーも完成する。",
                english: "The Tōkaidō Shinkansen and Kyoto Tower both open."
            )
        ),
        TimelineEvent(
            years: YearSpan(start: 1994),
            text: LocalizedText(
                japanese: "東寺と西本願寺が「古都京都の文化財」としてユネスコの世界遺産に登録される。",
                english: "Tō-ji and Nishi Hongan-ji are listed by UNESCO among the Historic Monuments of Ancient Kyoto."
            )
        ),
    ]

    static let kyotoToday = LocalizedText(
        japanese: "現在の京都駅ビルは原広司の設計で、1997年に開業した。"
            + "このタイムラインの寺院は、どれも駅から歩いて行ける距離にある。",
        english: "Kyoto Station's current building, designed by Hiroshi Hara, opened in 1997. "
            + "The temples on this timeline are all within walking distance of its gates."
    )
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
    @Environment(\.locale) private var locale

    var body: some View {
        HStack(alignment: .top, spacing: Space.pt18) {
            TimelineDot(color: TimelineEra.dots[era])
                .padding(.top, Space.pt3)
            VStack(alignment: .leading, spacing: Space.pt2) {
                event.years.text
                    .jrTextStyle(.year)
                    .foregroundStyle(Color(TimelineEra.years[era]))
                Text(event.text.resolved(for: locale))
                    .jrTextStyle(.body)
                    .foregroundStyle(Color(.textBody))
                    .fixedSize(horizontal: false, vertical: true)
                if let source = event.source {
                    SourceCredit(source: source)
                        .padding(.top, Space.pt4)
                }
            }
        }
        .padding(.bottom, Space.pt28)
        .accessibilityElement(children: event.source == nil ? .combine : .contain)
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
    let text: LocalizedText
    let onNearby: (() -> Void)?
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(alignment: .leading, spacing: Space.pt10) {
            HStack {
                Text("現在")
                    .jrTextStyle(.titleToday)
                    .foregroundStyle(Color(.onDark))
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
                Text("いま")
                    .jrTextStyle(.badge)
                    .foregroundStyle(Color(.onColored))
                    .padding(.horizontal, Space.pt10)
                    .frame(minHeight: 24)
                    .background(Color(.accentStrong), in: Capsule())
            }
            Text(text.resolved(for: locale))
                .jrTextStyle(.body)
                .foregroundStyle(Color(.onDarkBody))
                .fixedSize(horizontal: false, vertical: true)
            if let onNearby {
                JRButton(title: "周辺スポットを見る", icon: .map, kind: .small, action: onNearby)
                    .accessibilityIdentifier("history.nearby")
            }
        }
        .padding(Space.pt16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.inkSurface), in: RoundedRectangle(cornerRadius: Radius.pt16, style: .continuous))
    }
}

struct HistoryTimeline: View {
    let events: [TimelineEvent]
    let today: LocalizedText?
    let isAnimated: Bool
    let onNearby: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(events.enumerated()), id: \.offset) { index, event in
                TimelineEventRow(event: event, era: TimelineEra.index(of: index, count: events.count))
            }
            if let today {
                HStack(alignment: .top, spacing: Space.pt18) {
                    NowMarker(isAnimated: isAnimated)
                        .padding(.leading, -9)
                    TodayCard(text: today, onNearby: onNearby)
                }
                .padding(.bottom, Space.pt16)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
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

import SwiftUI

struct StationHistorySection: View {
    let page: HistoryPage
    var isAnimated = true
    var onNearby: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: Space.pt28) {
            if let header = page.header {
                HistoryHeaderCard(header: header)
            }
            if page.hasTimeline {
                HistoryTimelineSection(page: page, isAnimated: isAnimated, onNearby: onNearby)
            }
            if !page.glossary.isEmpty {
                GlossaryList(entries: page.glossary)
                    .accessibilityElement(children: .contain)
                    .accessibilityIdentifier("history.glossary")
            }
            if !page.curiosities.isEmpty {
                CuriosityList(curiosities: page.curiosities)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("history")
    }
}

struct HistoryHeaderCard: View {
    let header: HistoryHeader
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(alignment: .leading, spacing: Space.pt6) {
            Text(header.kicker.resolved(for: locale))
                .textCase(.uppercase)
                .jrTextStyle(.eyebrow)
                .foregroundStyle(Color(.historyOnDark))
            if let title = header.title {
                Text(title.resolved(for: locale))
                    .jrTextStyle(.titleStory)
                    .foregroundStyle(Color(.onDark))
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("history.title")
            }
            if let intro = header.intro {
                Text(intro.resolved(for: locale))
                    .jrTextStyle(.bodyIntro)
                    .foregroundStyle(Color(.onDarkSecondary))
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("history.intro")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Space.pt20)
        .background(Color(.inkSurface), in: RoundedRectangle(cornerRadius: Radius.pt18, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("history.header")
    }
}

struct HistoryTimelineSection: View {
    let page: HistoryPage
    let isAnimated: Bool
    let onNearby: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: Space.pt14) {
            Text("年表")
                .jrTextStyle(.heading)
                .foregroundStyle(Color(.ink))
                .accessibilityAddTraits(.isHeader)
                .padding(.horizontal, Space.pt4)
            HistoryTimeline(events: page.events, today: page.today, isAnimated: isAnimated, onNearby: onNearby)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("history.timeline")
            ForEach(page.sources, id: \.self) { source in
                SourceCredit(source: source)
                    .padding(.horizontal, Space.pt4)
            }
        }
    }
}

struct CuriosityList: View {
    let curiosities: [Curiosity]

    var body: some View {
        VStack(alignment: .leading, spacing: Space.pt14) {
            Text("豆知識")
                .jrTextStyle(.heading)
                .foregroundStyle(Color(.ink))
                .accessibilityAddTraits(.isHeader)
                .padding(.horizontal, Space.pt4)
            ForEach(curiosities) { curiosity in
                CuriosityCard(curiosity: curiosity)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("history.curiosities")
    }
}

struct CuriosityCard: View {
    let curiosity: Curiosity
    @State private var isOpen: Bool
    @Environment(\.locale) private var locale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(curiosity: Curiosity, isOpen: Bool = false) {
        self.curiosity = curiosity
        _isOpen = State(initialValue: isOpen)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let title = curiosity.title {
                Button(action: toggle) {
                    CuriosityTitle(title: title.resolved(for: locale), isOpen: isOpen)
                }
                .buttonStyle(.plain)
                .accessibilityValue(Text(isOpen ? "開いています" : "閉じています"))
                .accessibilityIdentifier("history.curiosity.\(curiosity.id)")
            }
            if isOpen || curiosity.title == nil {
                CuriosityBody(curiosity: curiosity)
                    .padding(.top, curiosity.title == nil ? Space.pt16 : 0)
                    .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.surface), in: RoundedRectangle(cornerRadius: Radius.pt16, style: .continuous))
    }

    func toggle() {
        withAnimation(Motion.respecting(reduceMotion, Motion.snappy)) { isOpen.toggle() }
    }
}

struct CuriosityTitle: View {
    let title: String
    let isOpen: Bool

    var body: some View {
        HStack(spacing: Space.pt12) {
            Text(title)
                .jrTextStyle(.term)
                .foregroundStyle(Color(.ink))
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            JRIcon(resource: .chevronRight, size: Size.icon)
                .foregroundStyle(Color(.textLabel))
                .rotationEffect(.degrees(isOpen ? -90 : 90))
        }
        .padding(.horizontal, Space.pt16)
        .padding(.vertical, Space.pt12)
        .frame(minHeight: 56)
        .contentShape(Rectangle())
    }
}

struct CuriosityBody: View {
    let curiosity: Curiosity
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(alignment: .leading, spacing: Space.pt6) {
            Text(curiosity.text.resolved(for: locale))
                .jrTextStyle(.bodyCompact)
                .foregroundStyle(Color(.textBody))
                .fixedSize(horizontal: false, vertical: true)
            if let source = curiosity.source {
                SourceCredit(source: source)
            }
        }
        .padding(.horizontal, Space.pt16)
        .padding(.bottom, Space.pt16)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("history.curiosity.\(curiosity.id).text")
    }
}

import SwiftUI

struct StationScreen: View {
    let id: String
    var isAnimated = true
    var section = Segment.overview.id
    @Environment(\.stationStore) private var store

    var body: some View {
        LoadingView(
            load: { [store, id] in try await StationContent.load(id: id, from: store) },
            isAnimated: isAnimated,
            content: { content in
                StationJourneyView(
                    journey: StationJourney(content: content, store: store), isAnimated: isAnimated, section: section
                )
            },
            placeholder: { StationSkeleton() }
        )
        .background(Color(.bgPage))
        .screenChrome()
    }
}

struct StationOverview: View {
    let content: StationContent
    var isAnimated = true
    var showsMap = true
    @State private var lines: [StationLineItem]
    @State private var section: String
    @State private var topInset: CGFloat = 0
    @State private var walk: StationWalk
    @Environment(Router.self) private var router

    init(
        content: StationContent, isAnimated: Bool = true, section: String = Segment.overview.id,
        showsMap: Bool = true, walk: StationWalk? = nil
    ) {
        self.content = content
        self.isAnimated = isAnimated
        self.showsMap = showsMap
        _lines = State(initialValue: content.lines)
        _section = State(initialValue: section)
        _walk = State(initialValue: walk ?? .alone(content))
    }

    private var detail: StationDetail { content.detail }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.pt16) {
                StationSectionHeader(
                    page: walk.page, section: section, topInset: topInset, isAnimated: isAnimated, showsMap: showsMap
                )
                SegmentedControl(options: Segment.sections(hasHistory: content.hasHistory), selection: $section)
                    .accessibilityIdentifier("station.sections")
                    .padding(.horizontal, Space.pt16)
                    .reveal(order: 2, isAnimated: isAnimated)
                sectionContent
                    .padding(.horizontal, Space.pt16)
                    .reveal(order: 3, isAnimated: isAnimated)
                CreditsFooter(credits: content.credits(for: section))
                    .padding(.horizontal, Space.pt16)
                    .padding(.top, Space.pt16)
            }
            .padding(.bottom, Space.pt40 + walk.page.pin.filler)
        }
        .modifier(PinnedPage(pin: walk.page.pin))
        .background(Color(.bgPage))
        .ignoresSafeArea(edges: .top)
        .onGeometryChange(for: CGFloat.self) {
            $0.safeAreaInsets.top
        } action: {
            topInset = $0
        }
        .accessibilityIdentifier("station.\(detail.id)")
    }

    @ViewBuilder private var sectionContent: some View {
        switch section {
        case Segment.history.id:
            StationHistorySection(
                page: HistoryPage(history: content.history),
                isAnimated: isAnimated,
                onNearby: nearby
            )
        case Segment.explore.id:
            ExploreSection(places: content.places, onOpen: router.open(_:))
        default:
            overview
        }
    }

    private var overview: some View {
        VStack(alignment: .leading, spacing: Space.pt24) {
            let stats = StationFacts.stats(for: detail, lineCount: content.ownLineCount)
            if !stats.isEmpty {
                StatGrid(stats: stats)
                    .accessibilityElement(children: .contain)
                    .accessibilityIdentifier("station.stats")
            }
            if !lines.isEmpty {
                StationLinesSection(
                    lines: $lines,
                    otherLines: StationFacts.otherLines(detail.otherLines),
                    open: walk.openLines,
                    actions: StationLineActions(
                        onDepart: walk.journey.prepare, onLeave: walk.leaving(orOpen: router.open(stop:)),
                        onOpenPage: router.openLine
                    )
                )
            }
            StationAboutSection(about: detail.about, fact: content.fact)
            StationLinks(content: content, section: $section)
        }
    }
}

struct StationAboutSection: View {
    let about: LocalizedText?
    let fact: TownFact?

    var body: some View {
        if let about {
            VStack(alignment: .leading, spacing: Space.pt10) {
                Text("駅について")
                    .jrTextStyle(.heading)
                    .foregroundStyle(Color(.ink))
                    .accessibilityAddTraits(.isHeader)
                Prose(text: about)
                    .accessibilityIdentifier("station.about")
            }
            .padding(.horizontal, Space.pt4)
        }
        if let fact {
            TownFactCard(fact: fact)
        }
    }
}

struct StationLinks: View {
    let content: StationContent
    @Binding var section: String

    var body: some View {
        VStack(spacing: Space.pt10) {
            if content.hasHistory {
                NavCard(
                    title: "この地域の歴史", subtitle: "駅と町の年表、用語集",
                    icon: .clockHistory, style: .dark, action: showHistory
                )
                .accessibilityIdentifier("station.history")
            }
            if content.hasPlaces {
                NavCard(
                    title: "周辺の見どころ", subtitle: "徒歩圏内の寺院・グルメ・博物館",
                    icon: .walker, style: .light, action: showExplore
                )
                .accessibilityIdentifier("station.nearby")
            }
        }
    }
}

extension StationOverview {
    var nearby: (() -> Void)? {
        guard content.hasPlaces else { return nil }
        return showExplore
    }

    func showExplore() {
        section = Segment.explore.id
    }
}

extension StationLinks {
    func showHistory() {
        section = Segment.history.id
    }

    func showExplore() {
        section = Segment.explore.id
    }
}

extension Router {
    func open(stop: LineStop) {
        open(.station(stop.station.id))
    }

    func openLine(_ id: String) {
        open(.line(id))
    }
}

struct StationSkeleton: View {
    var body: some View {
        StationSkeletonPage()
            .ignoresSafeArea(edges: .top)
    }
}

struct StationSkeletonPage: View {
    var body: some View {
        VStack(alignment: .leading, spacing: Space.pt16) {
            SkeletonBlock(height: 260, radius: 0)
            SkeletonLines(first: 0.4, second: 0.7).padding(.horizontal, Space.pt20)
            SkeletonStatGrid().padding(.horizontal, Space.pt16)
            SkeletonListCard(rows: 3).padding(.horizontal, Space.pt16)
            Spacer(minLength: 0)
        }
    }
}

#Preview("Station · Overview") {
    StationOverview(content: StationSample.content, isAnimated: false)
        .environment(Router())
}

#Preview("Station · History") {
    StationOverview(content: StationSample.content, isAnimated: false, section: Segment.history.id)
        .environment(Router())
}

#Preview("Station · Explore") {
    StationOverview(
        content: StationSample.exploring, isAnimated: false, section: Segment.explore.id, showsMap: false
    )
    .environment(Router())
}

#Preview("Station · Loading") {
    StationSkeleton().shimmering(false)
}

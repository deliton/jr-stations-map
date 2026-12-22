import SwiftUI

struct StationScreen: View {
    let id: String
    var isAnimated = true
    @Environment(\.stationStore) private var store

    var body: some View {
        LoadingView(
            load: { [store, id] in try await StationContent.load(id: id, from: store) },
            isAnimated: isAnimated,
            content: { content in
                StationJourneyView(journey: StationJourney(content: content, store: store), isAnimated: isAnimated)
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
    @State private var lines: [StationLineItem]
    @State private var section: String
    @State private var walk: StationWalk
    @Environment(Router.self) private var router

    init(
        content: StationContent, isAnimated: Bool = true, section: String = Segment.overview.id,
        walk: StationWalk? = nil
    ) {
        self.content = content
        self.isAnimated = isAnimated
        _lines = State(initialValue: content.lines)
        _section = State(initialValue: section)
        _walk = State(initialValue: walk ?? .alone(content))
    }

    private var detail: StationDetail { content.detail }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.pt16) {
                StationPhotoHero(photos: detail.photos, stretch: walk.page.pin.stretch)
                TitleBlock(
                    eyebrow: StationFacts.eyebrow(for: detail),
                    name: detail.summary.name,
                    subtitle: StationFacts.subtitle(for: detail)
                )
                .reveal(order: 1, isAnimated: isAnimated)
                SegmentedControl(options: Segment.sections(hasHistory: content.hasHistory), selection: $section)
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
        .accessibilityIdentifier("station.\(detail.id)")
    }

    @ViewBuilder private var sectionContent: some View {
        switch section {
        case Segment.history.id:
            StationHistorySection(
                page: HistoryPage(history: content.history, station: detail.summary.name),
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
                        onDepart: walk.journey.prepare, onLeave: leave, onOpenPage: router.openLine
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

    func leave(by departure: StationDeparture) async -> Bool {
        if await walk.leave(by: departure) {
            return true
        }
        router.open(stop: departure.stop)
        return false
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

    func openStation(_ id: String) {
        open(.station(id))
    }

    func openLine(_ id: String) {
        open(.line(id))
    }
}

struct StationSkeleton: View {
    var body: some View {
        VStack(alignment: .leading, spacing: Space.pt16) {
            SkeletonBlock(height: 260, radius: 0)
            SkeletonLines(first: 0.4, second: 0.7).padding(.horizontal, Space.pt20)
            SkeletonStatGrid().padding(.horizontal, Space.pt16)
            SkeletonListCard(rows: 3).padding(.horizontal, Space.pt16)
            Spacer(minLength: 0)
        }
        .ignoresSafeArea(edges: .top)
    }
}

#Preview("Station · Overview") {
    StationOverview(content: StationSample.content, isAnimated: false)
        .environment(Router())
}

#Preview("Station · Loading") {
    StationSkeleton().shimmering(false)
}

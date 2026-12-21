import SwiftUI

struct StationScreen: View {
    let id: String
    var isAnimated = true
    @Environment(\.stationStore) private var store

    var body: some View {
        LoadingView(
            load: { [store, id] in try await StationContent.load(id: id, from: store) },
            isAnimated: isAnimated,
            content: { StationOverview(content: $0, isAnimated: isAnimated) },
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
    @State private var section = Segment.overview.id
    @Environment(Router.self) private var router

    init(content: StationContent, isAnimated: Bool = true) {
        self.content = content
        self.isAnimated = isAnimated
        _lines = State(initialValue: content.lines)
    }

    private var detail: StationDetail { content.detail }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.pt16) {
                StationPhotoHero(photos: detail.photos)
                TitleBlock(
                    eyebrow: StationFacts.eyebrow(for: detail) ?? detail.summary.name,
                    name: detail.summary.name,
                    subtitle: StationFacts.subtitle(for: detail)
                )
                .reveal(order: 1, isAnimated: isAnimated)
                SegmentedControl(options: Segment.stationSections, selection: $section)
                    .padding(.horizontal, Space.pt16)
                    .reveal(order: 2, isAnimated: isAnimated)
                sectionContent
                    .padding(.horizontal, Space.pt16)
                    .reveal(order: 3, isAnimated: isAnimated)
            }
            .padding(.bottom, Space.pt40)
        }
        .background(Color(.bgPage))
        .ignoresSafeArea(edges: .top)
        .accessibilityIdentifier("station.\(detail.id)")
    }

    @ViewBuilder private var sectionContent: some View {
        switch section {
        case Segment.history.id:
            ComingSoon(title: "歴史")
        case Segment.explore.id:
            ComingSoon(title: "周辺")
        default:
            overview
        }
    }

    private var overview: some View {
        VStack(alignment: .leading, spacing: Space.pt24) {
            let stats = StationFacts.stats(for: detail, lineCount: lines.count)
            if !stats.isEmpty {
                StatGrid(stats: stats)
                    .accessibilityElement(children: .contain)
                    .accessibilityIdentifier("station.stats")
            }
            if !lines.isEmpty {
                StationLinesSection(
                    lines: $lines,
                    otherLines: StationFacts.otherLines(detail.otherLines),
                    onOpen: { router.open(.station($0.station.id)) }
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
                    icon: .clockHistory, style: .dark, action: { section = Segment.history.id }
                )
                .accessibilityIdentifier("station.history")
            }
            if content.hasPlaces {
                NavCard(
                    title: "周辺の見どころ", subtitle: "徒歩圏内の寺院・グルメ・博物館",
                    icon: .walker, style: .light, action: { section = Segment.explore.id }
                )
                .accessibilityIdentifier("station.nearby")
            }
        }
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

import SwiftUI

struct StationScreen: View {
    let id: String
    var isAnimated = true
    @Environment(\.stationStore) private var store

    var body: some View {
        LoadingView(
            load: { [store, id] in try await store?.station(id: id) },
            isAnimated: isAnimated,
            content: { StationShell(station: $0, isAnimated: isAnimated) },
            placeholder: { StationSkeleton() }
        )
        .background(Color(.bgPage))
        .screenChrome()
    }
}

struct StationShell: View {
    let station: StationDetail
    let isAnimated: Bool
    @State private var section: String

    init(station: StationDetail, isAnimated: Bool = true, section: String = Segment.overview.id) {
        self.station = station
        self.isAnimated = isAnimated
        _section = State(initialValue: section)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.pt16) {
                CachedPhoto(photo: station.photos.first)
                    .frame(height: 260)
                TitleBlock(eyebrow: Self.eyebrow(for: station), name: station.summary.name, subtitle: subtitle)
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
        .ignoresSafeArea(edges: .top)
        .accessibilityIdentifier("station.\(station.id)")
    }

    @ViewBuilder private var sectionContent: some View {
        switch section {
        case Segment.history.id:
            ComingSoon(title: "歴史")
        case Segment.explore.id:
            ComingSoon(title: "周辺")
        default:
            VStack(alignment: .leading, spacing: Space.pt12) {
                LineBadgeGroup(lines: station.lines.map { RailLine($0.line) })
                ComingSoon(title: "概要")
            }
        }
    }

    static var englishList: ListFormatStyle<StringStyle, [String]> {
        ListFormatStyle<StringStyle, [String]>.list(type: .and).locale(Locale(identifier: "en"))
    }

    static func eyebrow(for station: StationDetail) -> LocalizedText {
        if let city = station.summary.city {
            return city
        }
        if let prefecture = station.prefecture {
            return prefecture
        }
        return station.summary.name
    }

    private var subtitle: LocalizedText {
        let companies = station.operators.map(\.name)
        let japanese =
            ([station.summary.reading].compactMap { $0 } + [companies.map(\.japanese).joined(separator: "・")])
        return LocalizedText(
            japanese: japanese.filter { !$0.isEmpty }.joined(separator: " · "),
            english: companies.map(\.english).formatted(Self.englishList)
        )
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

#Preview("Station · Kyoto shell") {
    StationShell(station: PreviewData.kyoto, isAnimated: false)
        .environment(Router())
}

#Preview("Station · Loading") {
    StationSkeleton().shimmering(false)
}

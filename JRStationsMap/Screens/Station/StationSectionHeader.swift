import SwiftUI

struct StationSectionHeader: View {
    static let mostlyHidden = 0.35

    let content: StationContent
    let section: String
    let topInset: CGFloat
    var isAnimated = true
    var showsMap = true
    @State private var isInView = true
    @State private var openMapWidth = ExploreMapFrame.openMapWidth

    private var isDark: Bool { section == Segment.history.id }

    var body: some View {
        header
            .overlay(alignment: .topTrailing) {
                OpenMapButton(station: content.detail.summary, kind: isDark ? .chipOnDark : .chip)
                    .onGeometryChange(for: CGFloat.self) {
                        $0.size.width
                    } action: {
                        openMapWidth = max(ExploreMapFrame.openMapWidth, $0)
                    }
                    .padding(.top, topInset)
                    .padding(.trailing, Space.pt16)
            }
            .onScrollVisibilityChange(threshold: Self.mostlyHidden) { isInView = $0 }
            .preference(key: ScreenChromeKey.self, value: isDark && isInView ? .dark : nil)
            .background {
                if isDark && isInView && !UserDefaults.standard.bool(forKey: "probe.noCover") { LightStatusBar() }
            }
            .toolbarColorScheme(isDark && isInView ? .dark : nil, for: .navigationBar)
    }

    @ViewBuilder private var header: some View {
        switch section {
        case Segment.history.id:
            StationHistoryHeader(
                header: HistoryHeader(story: content.history.story, detail: content.detail), topInset: topInset
            )
        case Segment.explore.id:
            ExploreHeader(content: content, topInset: topInset, openMapWidth: openMapWidth, showsMap: showsMap)
        default:
            VStack(alignment: .leading, spacing: Space.pt16) {
                StationPhotoHero(photos: content.detail.photos)
                TitleBlock(
                    eyebrow: StationFacts.eyebrow(for: content.detail),
                    name: content.detail.summary.name,
                    subtitle: StationFacts.subtitle(for: content.detail)
                )
                .reveal(order: 1, isAnimated: isAnimated)
            }
        }
    }
}

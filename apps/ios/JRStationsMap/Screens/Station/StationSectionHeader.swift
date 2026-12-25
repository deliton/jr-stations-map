import SwiftUI

struct StationSectionHeader: View {
    let page: JourneyPage
    let section: String
    let topInset: CGFloat
    let isAnimated: Bool
    let showsMap: Bool
    @State private var isInView: Bool
    @State private var openMapWidth: CGFloat

    init(page: JourneyPage, section: String, topInset: CGFloat, isAnimated: Bool, showsMap: Bool) {
        self.page = page
        self.section = section
        self.topInset = topInset
        self.isAnimated = isAnimated
        self.showsMap = showsMap
        _isInView = State(initialValue: true)
        _openMapWidth = State(initialValue: ExploreMapFrame.openMapWidth)
    }

    private var content: StationContent { page.content }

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
            .onGeometryChange(for: Bool.self) { [topInset] in
                $0.frame(in: .global).maxY > topInset / 2
            } action: {
                isInView = $0
            }
            .preference(key: DarkHeaderKey.self, value: isDark && isInView)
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
                StationPhotoHero(photos: content.detail.photos, stretch: page.pin.stretch)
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

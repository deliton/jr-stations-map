import SwiftUI

struct JRCatalogSearch: View {
    @State private var query = "Kyo"
    @State private var emptyQuery = ""

    static let results = [
        JRSearchResult(
            title: "Kyoto",
            japanese: "京都",
            icon: .train,
            tint: JRPalette.ink,
            lines: [.kyoto, .sagano, .nara],
            meta: "Station · 5 lines",
            distance: "420 m"
        ),
        JRSearchResult(
            title: "Kyoto Tower",
            japanese: "京都タワー",
            icon: .tower,
            tint: JRPalette.sights,
            iconForeground: JRPalette.ink,
            meta: "View · Open until 21:00"
        ),
    ]

    var body: some View {
        JRCatalogSection(id: "search", title: "Search") {
            JRSearchField(text: $query)
            JRSearchField(text: $emptyQuery)
            VStack(spacing: 0) {
                JRSearchSectionHeader(title: "Stations")
                ForEach(JRCatalogSearch.results) { result in
                    JRSearchResultRow(result: result, query: query, action: JRCatalog.none)
                }
                JRResultsCount(count: JRCatalogSearch.results.count)
                JRResultsCount(count: 1)
                JRSearchSectionHeader(title: "Recent", isLoading: true)
                JRRecentSearchRow(text: "Fushimi Inari", action: JRCatalog.none)
                JRLoadingStatus(query: "Arashi")
                JRSkeletonRow()
                JRSkeletonRow()
                JREmptyState(query: "Zzz")
            }
            .background(JRPalette.surface, in: .rect(cornerRadius: JRRadius.radius18))
        }
    }
}

struct JRCatalogTimeline: View {
    static let events = [
        JRTimelineEvent(year: "1877", text: "Kyoto Station opens on the line to Kobe."),
        JRTimelineEvent(year: "1914", text: "A second station building opens."),
        JRTimelineEvent(year: "1952", text: "The third building replaces it after a fire."),
        JRTimelineEvent(year: "1997", text: "The current station designed by Hiroshi Hara opens."),
    ]

    var body: some View {
        JRCatalogSection(id: "timeline", title: "Timeline") {
            JRTimeline(events: JRCatalogTimeline.events)
                .padding(JRSpacing.space16)
                .background(JRPalette.surface, in: .rect(cornerRadius: JRRadius.radius18))
            JRTodayCard(text: "Trains every few minutes. Ramen Street is open.", action: JRCatalog.none)
        }
    }
}

#Preview {
    ScrollView {
        VStack(spacing: 32) {
            JRCatalogSearch()
            JRCatalogTimeline()
        }
        .padding()
    }
    .background(JRPalette.canvas.color)
}

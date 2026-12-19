import SwiftUI

struct SearchTile {
    let icon: ImageResource
    let background: ColorResource
    let foreground: ColorResource
    let iconSize: CGFloat

    static let station = SearchTile(icon: .train, background: .inkSurface, foreground: .onDark, iconSize: Size.icon)
    static let recent = SearchTile(
        icon: .clockRecent, background: .surfaceSunken, foreground: .textLabel, iconSize: Size.iconMD
    )

    static func line(_ line: RailLine) -> SearchTile {
        SearchTile(icon: .line, background: line.color, foreground: .onColored, iconSize: Size.icon)
    }

    static func place(_ icon: ImageResource, layer: PinLayer) -> SearchTile {
        SearchTile(icon: icon, background: layer.tint, foreground: layer.onTint, iconSize: Size.icon)
    }
}

struct SearchTileView: View {
    let tile: SearchTile

    var body: some View {
        JRIcon(resource: tile.icon, size: tile.iconSize)
            .foregroundStyle(Color(tile.foreground))
            .frame(width: Size.tile, height: Size.tile)
            .background(Color(tile.background), in: RoundedRectangle(cornerRadius: Radius.pt12, style: .continuous))
    }
}

struct SearchHighlight: Equatable {
    let prefix: String
    let match: String
    let suffix: String

    init(_ name: String, query: String) {
        let needle = query.trimmingCharacters(in: .whitespaces)
        let options: String.CompareOptions = [.caseInsensitive, .diacriticInsensitive]
        guard !needle.isEmpty, let range = name.range(of: needle, options: options) else {
            prefix = name
            match = ""
            suffix = ""
            return
        }
        prefix = String(name[..<range.lowerBound])
        match = String(name[range])
        suffix = String(name[range.upperBound...])
    }

    var text: Text {
        var bold = AttributedString(match)
        bold[AttributeScopes.SwiftUIAttributes.FontAttribute.self] = Font.custom(
            "SpaceGrotesk-Bold", size: JRTextStyle.resultName.size
        )
        return Text(AttributedString(prefix) + bold + AttributedString(suffix))
    }
}

struct SearchResult: Identifiable {
    let name: String
    let kanji: String
    let meta: String
    let tile: SearchTile
    var lines: [RailLine] = []
    var trailing: String?

    var id: String { name }

    static let kyoStations: [SearchResult] = [
        SearchResult(
            name: "Kyoto", kanji: "京都", meta: "Kyoto · Biwako · Sagano · Nara · Shinkansen", tile: .station,
            lines: [.kyoto, .biwako, .sagano, .nara, .shinkansen], trailing: "420 m"
        ),
        SearchResult(
            name: "Tokyo", kanji: "東京", meta: "Tōkaidō Shinkansen · many lines", tile: .station,
            lines: [.shinkansen], trailing: "≈ 370 km"
        ),
    ]

    static let kyoLines: [SearchResult] = [
        SearchResult(name: "Kyoto Line", kanji: "JR京都線", meta: "Kyoto → Osaka", tile: .line(.kyoto))
    ]

    static let kyoPlaces: [SearchResult] = [
        SearchResult(
            name: "Kyoto Tower", kanji: "京都タワー", meta: "View · Shimogyō", tile: .place(.tower, layer: .sights),
            trailing: "1 min"
        )
    ]
}

struct SearchRowStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(Self.fill(isPressed: configuration.isPressed))
    }

    static func fill(isPressed: Bool) -> Color {
        isPressed ? Color(.bgPage) : .clear
    }
}

struct SearchResultRow: View {
    let result: SearchResult
    let query: String
    let onSelect: (SearchResult) -> Void

    var body: some View {
        Button(action: select) {
            HStack(spacing: Space.pt12) {
                SearchTileView(tile: result.tile)
                VStack(alignment: .leading, spacing: Space.pt2) {
                    HStack(alignment: .firstTextBaseline, spacing: Space.pt6) {
                        SearchHighlight(result.name, query: query).text
                            .jrTextStyle(.resultName)
                            .foregroundStyle(Color(.ink))
                        Text(result.kanji)
                            .jrTextStyle(.jpResult)
                            .foregroundStyle(Color(.textSecondary))
                    }
                    .lineLimit(1)
                    HStack(spacing: Space.pt6) {
                        ForEach(result.lines) { LineChip(line: $0) }
                        Text(result.meta)
                            .jrTextStyle(.meta)
                            .foregroundStyle(Color(.textSecondary))
                            .lineLimit(1)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if let trailing = result.trailing {
                    Text(trailing)
                        .jrTextStyle(.captionStrong)
                        .foregroundStyle(Color(.textLabel))
                }
            }
            .padding(.vertical, Space.pt10)
            .padding(.horizontal, Space.pt16)
            .contentShape(Rectangle())
        }
        .buttonStyle(SearchRowStyle())
    }

    func select() {
        onSelect(result)
    }
}

struct RecentSearchRow: View {
    let text: String
    let onSelect: (String) -> Void

    var body: some View {
        Button(action: select) {
            HStack(spacing: Space.pt12) {
                SearchTileView(tile: .recent)
                Text(text)
                    .jrTextStyle(.placeholder)
                    .foregroundStyle(Color(.ink))
                Spacer(minLength: 0)
            }
            .padding(.vertical, Space.pt10)
            .padding(.horizontal, Space.pt16)
            .contentShape(Rectangle())
        }
        .buttonStyle(SearchRowStyle())
    }

    func select() {
        onSelect(text)
    }
}

struct SearchSectionHeader: View {
    let title: String
    let isLoading: Bool

    var body: some View {
        Text(title.uppercased())
            .jrTextStyle(.eyebrow)
            .foregroundStyle(Color(isLoading ? .textMuted : .textSecondary))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, Space.pt14)
            .padding(.horizontal, Space.pt16)
            .padding(.bottom, Space.pt4)
            .accessibilityAddTraits(.isHeader)
    }
}

struct SearchResultsList: View {
    let query: String
    let onSelect: (SearchResult) -> Void

    private var groups: [(title: String, results: [SearchResult])] {
        [("Stations", SearchResult.kyoStations), ("Lines", SearchResult.kyoLines), ("Places", SearchResult.kyoPlaces)]
    }

    private var count: Int {
        groups.map(\.results.count).reduce(0, +)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SearchStatusLine(text: SearchStatusLine.summary(count: count, query: query), isLoading: false)
            ForEach(groups, id: \.title) { group in
                SearchSectionHeader(title: group.title, isLoading: false)
                ForEach(group.results) { SearchResultRow(result: $0, query: query, onSelect: onSelect) }
            }
        }
        .background(Color(.surface))
    }
}

struct RecentSearches: View {
    let items: [String]
    let onSelect: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SearchSectionHeader(title: "Recent", isLoading: false)
            ForEach(items, id: \.self) { RecentSearchRow(text: $0, onSelect: onSelect) }
        }
        .background(Color(.surface))
    }
}

#Preview("SearchResultRow · Results", traits: .sizeThatFitsLayout) {
    PreviewPair(inset: 0) { SearchResultsList(query: "Kyo") { _ in } }
}

#Preview("SearchResultRow · Recent", traits: .sizeThatFitsLayout) {
    PreviewPair(inset: 0) { RecentSearches(items: ["Fushimi Inari", "Arashiyama", "Nara Line"]) { _ in } }
}

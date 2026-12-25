import SwiftUI

struct SearchTile {
    let icon: ImageResource
    let background: Color
    let foreground: Color
    let iconSize: CGFloat

    static let station = SearchTile(
        icon: .train, background: Color(.inkSurface), foreground: Color(.onDark), iconSize: Size.icon)
    static let recent = SearchTile(
        icon: .clockRecent, background: Color(.surfaceSunken), foreground: Color(.textLabel), iconSize: Size.iconMD
    )

    static func line(_ line: RailLine) -> SearchTile {
        SearchTile(
            icon: .line, background: line.badge.fill.color, foreground: line.badge.label.color, iconSize: Size.icon)
    }

    static func place(_ icon: ImageResource, layer: PinLayer) -> SearchTile {
        SearchTile(icon: icon, background: Color(layer.tint), foreground: Color(layer.onTint), iconSize: Size.icon)
    }
}

struct SearchTileView: View {
    let tile: SearchTile

    var body: some View {
        JRIcon(resource: tile.icon, size: tile.iconSize)
            .foregroundStyle(tile.foreground)
            .frame(width: Size.tile, height: Size.tile)
            .background(tile.background, in: RoundedRectangle(cornerRadius: Radius.pt12, style: .continuous))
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
    let name: LocalizedText
    let meta: LocalizedText
    let tile: SearchTile
    var lines: [RailLine] = []
    var trailing: TravelDistance?
    var route: Route?

    var id: String { route?.path ?? name.japanese }

    static let kyoStations: [SearchResult] = [
        SearchResult(
            name: LocalizedText(japanese: "京都", english: "Kyoto"),
            meta: LocalizedText(
                japanese: "京都 · 琵琶湖 · 嵯峨野 · 奈良 · 新幹線", english: "Kyoto · Biwako · Sagano · Nara · Shinkansen"
            ),
            tile: .station, lines: [.kyoto, .biwako, .sagano, .nara, .shinkansen], trailing: .meters(420)
        ),
        SearchResult(
            name: LocalizedText(japanese: "東京", english: "Tokyo"),
            meta: LocalizedText(japanese: "東海道新幹線 · ほか多数の路線", english: "Tōkaidō Shinkansen · many lines"),
            tile: .station, lines: [.shinkansen], trailing: .roughKilometers(370)
        ),
    ]

    static let kyoLines: [SearchResult] = [
        SearchResult(
            name: LocalizedText(japanese: "JR京都線", english: "Kyoto Line"),
            meta: LocalizedText(japanese: "京都 → 大阪", english: "Kyoto → Osaka"), tile: .line(.kyoto)
        )
    ]

    static let kyoPlaces: [SearchResult] = [
        SearchResult(
            name: LocalizedText(japanese: "京都タワー", english: "Kyoto Tower"),
            meta: LocalizedText(japanese: "展望 · 下京区", english: "View · Shimogyō"), tile: .place(.tower, layer: .sights),
            trailing: .walk(minutes: 1)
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
    @Environment(\.locale) private var locale

    var body: some View {
        Button(action: select) {
            HStack(spacing: Space.pt12) {
                SearchTileView(tile: result.tile)
                VStack(alignment: .leading, spacing: Space.pt2) {
                    HStack(alignment: .firstTextBaseline, spacing: Space.pt6) {
                        SearchHighlight(result.name.resolved(for: locale), query: query).text
                            .jrTextStyle(.resultName)
                            .foregroundStyle(Color(.ink))
                        Text(result.name.counterpart(for: locale))
                            .jrTextStyle(.jpResult)
                            .foregroundStyle(Color(.textSecondary))
                            .accessibilityHidden(true)
                    }
                    .lineLimit(1)
                    HStack(spacing: Space.pt6) {
                        ForEach(result.lines) { LineChip(line: $0) }
                        Text(result.meta.resolved(for: locale))
                            .jrTextStyle(.meta)
                            .foregroundStyle(Color(.textSecondary))
                            .lineLimit(1)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if let trailing = result.trailing {
                    trailing.text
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
    let title: LocalizedStringKey
    let isLoading: Bool

    var body: some View {
        Text(title)
            .textCase(.uppercase)
            .jrTextStyle(.eyebrow)
            .foregroundStyle(Color(isLoading ? .textMuted : .textSecondary))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, Space.pt14)
            .padding(.horizontal, Space.pt16)
            .padding(.bottom, Space.pt4)
            .accessibilityAddTraits(.isHeader)
    }
}

struct SearchGroup: Identifiable {
    let id: String
    let title: LocalizedStringKey
    let results: [SearchResult]

    static var kyoSamples: [SearchGroup] {
        [
            SearchGroup(id: "stations", title: "駅", results: SearchResult.kyoStations),
            SearchGroup(id: "lines", title: "路線", results: SearchResult.kyoLines),
            SearchGroup(id: "places", title: "スポット", results: SearchResult.kyoPlaces),
        ]
    }
}

struct SearchResultsList: View {
    let query: String
    var groups: [SearchGroup] = SearchGroup.kyoSamples
    let onSelect: (SearchResult) -> Void

    private var count: Int {
        groups.map(\.results.count).reduce(0, +)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SearchStatusLine(text: SearchStatusLine.summary(count: count, query: query), isLoading: false)
            ForEach(groups) { group in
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
            SearchSectionHeader(title: "最近の検索", isLoading: false)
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

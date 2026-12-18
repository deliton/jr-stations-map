import SwiftUI

enum JRCatalog {
    static var none: () -> Void { {} }
}

struct JRCatalogView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: JRSpacing.space40) {
                JRBilingualTitle(
                    title: "Design system",
                    japanese: "デザイン",
                    eyebrow: "JR Stations Map",
                    eyebrowTint: JRPalette.accentRed,
                    subtitle: "Tokens and components from the JR stations design."
                )
                .accessibilityIdentifier("designCatalog.title")
                JRCatalogColors()
                JRCatalogTypography()
                JRCatalogMetrics()
                JRCatalogIcons()
                JRCatalogControls()
                JRCatalogContent()
                JRCatalogSearch()
                JRCatalogTimeline()
                JRCatalogMap()
            }
            .padding(.horizontal, JRSpacing.space20)
            .padding(.vertical, JRSpacing.space24)
        }
        .background(JRPalette.canvas.color)
        .accessibilityIdentifier("designCatalog.scroll")
    }
}

struct JRCatalogSection<Content: View>: View {
    let id: String
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: JRSpacing.space16) {
            JRSectionHeader(title: title)
                .accessibilityIdentifier("designCatalog.section.\(id)")
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct JRCatalogGrid<Item: Identifiable, Cell: View>: View {
    let items: [Item]
    var columns = 3
    @ViewBuilder let cell: (Item) -> Cell

    var body: some View {
        VStack(alignment: .leading, spacing: JRSpacing.space12) {
            ForEach(Array(stride(from: 0, to: items.count, by: columns)), id: \.self) { start in
                HStack(alignment: .top, spacing: JRSpacing.space12) {
                    ForEach(items[start..<min(start + columns, items.count)]) { item in
                        cell(item)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .accessibilityElement(children: .combine)
                    }
                    let filler = JRCatalogGrid.padding(for: items.count, start: start, columns: columns)
                    ForEach(0..<filler, id: \.self) { _ in
                        Color.clear.frame(maxWidth: .infinity, maxHeight: 1)
                    }
                }
            }
        }
    }

    static func padding(for count: Int, start: Int, columns: Int) -> Int {
        max(0, start + columns - count)
    }
}

struct JRCatalogCaption: View {
    let title: String
    var detail = ""

    var body: some View {
        VStack(alignment: .leading, spacing: JRSpacing.space2) {
            Text(title)
                .jrTextStyle(.caption)
                .foregroundStyle(JRPalette.ink)
            Text(detail)
                .jrTextStyle(.micro)
                .foregroundStyle(JRPalette.textMuted)
        }
    }
}

#Preview {
    JRCatalogView()
}

import SwiftUI

struct ListItem: Identifiable, Hashable {
    let title: LocalizedText
    let subtitle: LocalizedText
    let line: RailLine

    var id: String { title.japanese }

    static let kyotoLines: [ListItem] = [
        ListItem(
            title: LocalizedText(japanese: "JR京都線", english: "JR Kyoto Line"),
            subtitle: LocalizedText(japanese: "大阪・神戸方面", english: "To Osaka and Kobe"), line: .kyoto
        ),
        ListItem(
            title: LocalizedText(japanese: "嵯峨野線", english: "Sagano Line"),
            subtitle: LocalizedText(japanese: "二条・嵯峨嵐山方面", english: "To Nijō and Saga-Arashiyama"), line: .sagano
        ),
        ListItem(
            title: LocalizedText(japanese: "奈良線", english: "Nara Line"),
            subtitle: LocalizedText(japanese: "稲荷・宇治・奈良方面", english: "To Inari, Uji and Nara"), line: .nara
        ),
    ]
}

struct ListRow: View {
    let item: ListItem
    let showsDivider: Bool
    let onSelect: (ListItem) -> Void
    @Environment(\.locale) private var locale

    var body: some View {
        Button(action: select) {
            HStack(spacing: Space.pt14) {
                LineBar(line: item.line)
                VStack(alignment: .leading, spacing: Space.pt2) {
                    Text(item.title.resolved(for: locale))
                        .jrTextStyle(.button)
                        .foregroundStyle(Color(.ink))
                    Text(item.subtitle.resolved(for: locale))
                        .jrTextStyle(.caption)
                        .foregroundStyle(Color(.textSecondary))
                }
                Spacer(minLength: 0)
                JRIcon(resource: .chevronRight, size: Size.iconMD)
                    .foregroundStyle(Color(.ink))
            }
            .padding(.vertical, Space.pt14)
            .padding(.horizontal, Space.pt16)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .overlay(alignment: .bottom) {
            if showsDivider {
                Rectangle().fill(Color(.divider)).frame(height: 1)
            }
        }
    }

    func select() {
        onSelect(item)
    }
}

struct ListCard: View {
    let items: [ListItem]
    var onSelect: (ListItem) -> Void = { _ in }

    var body: some View {
        VStack(spacing: 0) {
            ForEach(items) { item in
                ListRow(item: item, showsDivider: item != items.last, onSelect: onSelect)
            }
        }
        .background(Color(.surface))
        .clipShape(RoundedRectangle(cornerRadius: Radius.pt18, style: .continuous))
    }
}

struct ListGroup: View {
    let title: LocalizedStringKey
    let items: [ListItem]
    var note: LocalizedText?
    var onSelect: (ListItem) -> Void = { _ in }
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(alignment: .leading, spacing: Space.pt10) {
            Text(title)
                .jrTextStyle(.heading)
                .foregroundStyle(Color(.ink))
                .padding(.horizontal, Space.pt4)
                .accessibilityAddTraits(.isHeader)
            ListCard(items: items, onSelect: onSelect)
            if let note {
                Text(note.resolved(for: locale))
                    .jrTextStyle(.caption)
                    .foregroundStyle(Color(.textSecondary))
                    .padding(.horizontal, Space.pt4)
            }
        }
    }
}

#Preview("ListGroup · Lines", traits: .sizeThatFitsLayout) {
    PreviewPair {
        ListGroup(title: "この駅の路線", items: ListItem.kyotoLines, note: ListGroupPreview.note)
    }
}

#Preview("ListGroup · Single row", traits: .sizeThatFitsLayout) {
    PreviewPair { ListCard(items: [ListItem.kyotoLines[0]]) }
}

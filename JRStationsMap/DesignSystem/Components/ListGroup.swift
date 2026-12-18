import SwiftUI

struct ListItem: Identifiable, Hashable {
    let title: String
    let subtitle: String
    let line: RailLine

    var id: String { title }

    static let kyotoLines: [ListItem] = [
        ListItem(title: "JR Kyoto Line", subtitle: "To Osaka and Kobe", line: .kyoto),
        ListItem(title: "Sagano Line", subtitle: "To Nijō and Saga-Arashiyama", line: .sagano),
        ListItem(title: "Nara Line", subtitle: "To Inari, Uji and Nara", line: .nara),
    ]
}

struct ListRow: View {
    let item: ListItem
    let showsDivider: Bool
    let onSelect: (ListItem) -> Void

    var body: some View {
        Button(action: select) {
            HStack(spacing: Space.pt14) {
                LineBar(line: item.line)
                VStack(alignment: .leading, spacing: Space.pt2) {
                    Text(item.title)
                        .jrTextStyle(.button)
                        .foregroundStyle(Color(.ink))
                    Text(item.subtitle)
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
    let title: String
    let items: [ListItem]
    var note: String?
    var onSelect: (ListItem) -> Void = { _ in }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.pt10) {
            Text(title)
                .jrTextStyle(.heading)
                .foregroundStyle(Color(.ink))
                .padding(.horizontal, Space.pt4)
                .accessibilityAddTraits(.isHeader)
            ListCard(items: items, onSelect: onSelect)
            if let note {
                Text(note)
                    .jrTextStyle(.caption)
                    .foregroundStyle(Color(.textSecondary))
                    .padding(.horizontal, Space.pt4)
            }
        }
    }
}

#Preview("ListGroup · Lines", traits: .sizeThatFitsLayout) {
    PreviewPair {
        ListGroup(title: "Lines from here", items: ListItem.kyotoLines, note: ListGroupPreview.note)
    }
}

#Preview("ListGroup · Single row", traits: .sizeThatFitsLayout) {
    PreviewPair { ListCard(items: [ListItem.kyotoLines[0]]) }
}

import SwiftUI

struct KeyValue: Identifiable, Hashable {
    let key: String
    let value: String

    var id: String { key }

    static let toji: [KeyValue] = [
        KeyValue(
            key: "Market",
            value: "Kōbō-ichi flea market on the 21st of every month, marking the day of Kūkai’s death."
        ),
        KeyValue(key: "Hours", value: "[OPENING HOURS]"),
        KeyValue(
            key: "Getting there",
            value: "About 15 min walk south-west from Kyoto Station’s Hachijō exit."
        ),
    ]
}

struct KeyValueList: View {
    let rows: [KeyValue]

    var body: some View {
        VStack(spacing: 0) {
            ForEach(rows) { row in
                HStack(alignment: .top, spacing: Space.pt14) {
                    Text(row.key)
                        .jrTextStyle(.captionStrong)
                        .foregroundStyle(Color(.textSecondary))
                        .frame(width: 88, alignment: .leading)
                    Text(row.value)
                        .jrTextStyle(.bodyCompact)
                        .foregroundStyle(Color(.ink))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.vertical, Space.pt14)
                .padding(.horizontal, Space.pt16)
                .overlay(alignment: .bottom) {
                    if row != rows.last {
                        Rectangle().fill(Color(.divider)).frame(height: 1)
                    }
                }
                .accessibilityElement(children: .combine)
            }
        }
        .background(Color(.surface))
        .clipShape(RoundedRectangle(cornerRadius: Radius.pt18, style: .continuous))
    }
}

#Preview("KeyValueList · Facts", traits: .sizeThatFitsLayout) {
    PreviewPair { KeyValueList(rows: KeyValue.toji) }
}

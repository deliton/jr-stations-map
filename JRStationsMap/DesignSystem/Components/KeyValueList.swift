import SwiftUI

struct KeyValue: Identifiable, Hashable {
    let key: LocalizedText
    let value: LocalizedText

    var id: String { key.japanese + "|" + value.japanese }

    static let toji: [KeyValue] = [
        KeyValue(
            key: LocalizedText(japanese: "縁日", english: "Market"),
            value: LocalizedText(
                japanese: "毎月21日、空海の命日にちなむ弘法市（のみの市）が開かれる。",
                english: "Kōbō-ichi flea market on the 21st of every month, marking the day of Kūkai’s death."
            )
        ),
        KeyValue(
            key: LocalizedText(japanese: "拝観時間", english: "Hours"),
            value: LocalizedText(japanese: "[拝観時間]", english: "[OPENING HOURS]")
        ),
        KeyValue(
            key: LocalizedText(japanese: "アクセス", english: "Getting there"),
            value: LocalizedText(
                japanese: "京都駅八条口から南西へ徒歩約15分。",
                english: "About 15 min walk south-west from Kyoto Station’s Hachijō exit."
            )
        ),
    ]
}

struct KeyValueList: View {
    let rows: [KeyValue]
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let stacks = dynamicTypeSize.isAccessibilitySize
        let layout =
            stacks
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.pt4))
            : AnyLayout(HStackLayout(alignment: .top, spacing: Space.pt14))
        VStack(spacing: 0) {
            ForEach(rows) { row in
                layout {
                    Text(row.key.resolved(for: locale))
                        .jrTextStyle(.captionStrong)
                        .foregroundStyle(Color(.textSecondary))
                        .frame(width: stacks ? nil : 88, alignment: .leading)
                    Text(row.value.resolved(for: locale))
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

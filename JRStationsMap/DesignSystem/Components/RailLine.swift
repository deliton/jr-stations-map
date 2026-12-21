import SwiftUI

struct RailLine: Identifiable, Hashable {
    let name: LocalizedText
    let color: Color
    var isShinkansen = false
    let badge: LineSwatch

    var id: String { name.japanese }

    static let kyoto = RailLine(name: LocalizedText(japanese: "京都線", english: "Kyoto Line"), hex: "1E88FF")
    static let biwako = RailLine(name: LocalizedText(japanese: "琵琶湖線", english: "Biwako Line"), hex: "0FA394")
    static let sagano = RailLine(name: LocalizedText(japanese: "嵯峨野線", english: "Sagano Line"), hex: "B04ADB")
    static let nara = RailLine(name: LocalizedText(japanese: "奈良線", english: "Nara Line"), hex: "E8452C")
    static let shinkansen = RailLine(
        name: LocalizedText(japanese: "東海道新幹線", english: "Tōkaidō Shinkansen"), hex: "0B1220", isShinkansen: true
    )

    static let kyotoStation: [RailLine] = [.kyoto, .biwako, .sagano, .nara, .shinkansen]
}

extension RailLine {
    init(name: LocalizedText, hex: String?, isShinkansen: Bool = false) {
        self.init(
            name: name, color: LineColor.color(hex), isShinkansen: isShinkansen, badge: LineColor.swatch(hex)
        )
    }
}

struct LineBadge: View {
    let line: RailLine
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.locale) private var locale

    var body: some View {
        Text(line.name.resolved(for: locale))
            .jrTextStyle(.label)
            .foregroundStyle(line.badge.label.color)
            .padding(.vertical, Space.pt5)
            .padding(.horizontal, Space.pt10)
            .background(line.badge.fill.color, in: shape)
            .overlay {
                if line.isShinkansen && colorScheme == .dark {
                    shape.strokeBorder(Color(.chromeBorder), lineWidth: 1)
                }
            }
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Radius.pt8, style: .continuous)
    }
}

struct LineBadgeGroup: View {
    let lines: [RailLine]

    var body: some View {
        FlowLayout(spacing: Space.pt6) {
            ForEach(lines) { LineBadge(line: $0) }
        }
        .accessibilityElement(children: .combine)
    }
}

struct LineBar: View {
    let line: RailLine

    var body: some View {
        RoundedRectangle(cornerRadius: Radius.pt3, style: .continuous)
            .fill(line.color)
            .frame(width: 6, height: 36)
            .accessibilityHidden(true)
    }
}

struct LineChip: View {
    let line: RailLine
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        RoundedRectangle(cornerRadius: Radius.pt3, style: .continuous)
            .fill(line.color)
            .overlay {
                if line.isShinkansen && colorScheme == .dark {
                    RoundedRectangle(cornerRadius: Radius.pt3, style: .continuous)
                        .strokeBorder(Color(.chromeBorder), lineWidth: 1)
                }
            }
            .frame(width: 14, height: 6)
            .accessibilityHidden(true)
    }
}

#Preview("LineBadge · Badges", traits: .sizeThatFitsLayout) {
    PreviewPair { LineBadgeGroup(lines: RailLine.kyotoStation) }
}

#Preview("LineBadge · Bar and chip", traits: .sizeThatFitsLayout) {
    PreviewPair {
        HStack(spacing: Space.pt10) {
            LineBar(line: .kyoto)
            LineBar(line: .nara)
            LineChip(line: .sagano)
            LineChip(line: .biwako)
        }
    }
}

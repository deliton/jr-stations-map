import SwiftUI

struct ColorTokensPreview: View {
    private let columns = Array(repeating: GridItem(.flexible(), spacing: Space.pt8), count: 3)

    var body: some View {
        LazyVGrid(columns: columns, alignment: .leading, spacing: Space.pt10) {
            ForEach(JRPalette.colors, id: \.token) { color in
                HStack(spacing: Space.pt6) {
                    RoundedRectangle(cornerRadius: Radius.pt6, style: .continuous)
                        .fill(Color(color.resource))
                        .overlay(
                            RoundedRectangle(cornerRadius: Radius.pt6, style: .continuous)
                                .strokeBorder(Color(.divider), lineWidth: 1)
                        )
                        .frame(width: 24, height: 24)
                    Text(color.token)
                        .jrTextStyle(.smallLabel)
                        .foregroundStyle(Color(.textLabel))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
            }
        }
    }
}

struct TypeScalePreview: View {
    var body: some View {
        VStack(alignment: .leading, spacing: Space.pt10) {
            ForEach(JRTextStyle.all, id: \.token) { style in
                HStack(alignment: .firstTextBaseline, spacing: Space.pt10) {
                    Text(style.token)
                        .jrTextStyle(.smallLabel)
                        .foregroundStyle(Color(.textSecondary))
                        .frame(width: 96, alignment: .leading)
                    Text(sample(for: style))
                        .jrTextStyle(style)
                        .foregroundStyle(Color(.ink))
                        .lineLimit(1)
                }
            }
        }
    }

    private func sample(for style: JRTextStyle) -> String {
        style.fontName.hasPrefix("NotoSansJP") ? "京都駅" : "Kyoto"
    }
}

struct MetricScalePreview: View {
    let scale: [(name: String, value: CGFloat)]
    var showsRadius = false

    var body: some View {
        VStack(alignment: .leading, spacing: Space.pt6) {
            ForEach(scale, id: \.name) { step in
                HStack(spacing: Space.pt10) {
                    Text(step.name)
                        .jrTextStyle(.smallLabel)
                        .foregroundStyle(Color(.textSecondary))
                        .frame(width: 120, alignment: .leading)
                    bar(for: step.value)
                }
            }
        }
    }

    @ViewBuilder private func bar(for value: CGFloat) -> some View {
        if showsRadius {
            RoundedRectangle(cornerRadius: min(value, 20), style: .continuous)
                .fill(Color(.accent))
                .frame(width: 40, height: 40)
        } else {
            Rectangle()
                .fill(Color(.accent))
                .frame(width: value * 3, height: 10)
        }
    }
}

#Preview("Foundations · Colors", traits: .sizeThatFitsLayout) {
    PreviewPair { ColorTokensPreview() }
}

#Preview("Foundations · Type", traits: .sizeThatFitsLayout) {
    PreviewPair { TypeScalePreview() }
}

#Preview("Foundations · Spacing", traits: .sizeThatFitsLayout) {
    PreviewPair { MetricScalePreview(scale: Space.scale) }
}

#Preview("Foundations · Radius", traits: .sizeThatFitsLayout) {
    PreviewPair { MetricScalePreview(scale: Radius.scale, showsRadius: true) }
}

#Preview("Foundations · Sizes", traits: .sizeThatFitsLayout) {
    PreviewPair { MetricScalePreview(scale: Size.scale) }
}

import SwiftUI

struct JRListGroup<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        Group(subviews: content) { subviews in
            VStack(spacing: 0) {
                ForEach(subviews.indices, id: \.self) { index in
                    subviews[index]
                    if index < subviews.count - 1 {
                        Rectangle()
                            .fill(JRPalette.divider)
                            .frame(height: JRStroke.hairline)
                    }
                }
            }
        }
        .background(JRPalette.surface, in: .rect(cornerRadius: JRRadius.radius18))
    }
}

struct JRLineRow: View {
    let line: JRRailLine
    let destination: String

    var body: some View {
        HStack(spacing: JRSpacing.space14) {
            JRLineStripe(line: line)
            VStack(alignment: .leading, spacing: JRSpacing.space2) {
                Text(line.name)
                    .jrTextStyle(.bodyEmphasis)
                    .foregroundStyle(JRPalette.ink)
                Text(destination)
                    .jrTextStyle(.secondary)
                    .foregroundStyle(JRPalette.textMuted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, JRSpacing.space16)
        .padding(.vertical, JRSpacing.space14)
        .accessibilityElement(children: .combine)
    }
}

struct JRStat: Identifiable, Hashable {
    let label: String
    let value: String

    var id: String { label }
}

struct JRStatTile: View {
    let stat: JRStat

    var body: some View {
        VStack(alignment: .leading, spacing: JRSpacing.space2) {
            Text(stat.label)
                .jrTextStyle(.caption)
                .foregroundStyle(JRPalette.textMuted)
            Text(stat.value)
                .jrTextStyle(.title)
                .foregroundStyle(JRPalette.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(JRSpacing.space12)
        .background(JRPalette.surface, in: .rect(cornerRadius: JRRadius.radius14))
        .accessibilityElement(children: .combine)
    }
}

struct JRStatRow: View {
    let stats: [JRStat]

    var body: some View {
        HStack(spacing: JRSpacing.space8) {
            ForEach(stats) { stat in
                JRStatTile(stat: stat)
            }
        }
    }
}

struct JRIconTile: View {
    let icon: JRIcon
    var tint = JRPalette.track
    var foreground = JRPalette.ink
    var side = JRSize.control

    var body: some View {
        JRIconView(icon: icon, size: JRIconSize.xLarge)
            .foregroundStyle(foreground)
            .frame(width: side, height: side)
            .background(tint, in: .rect(cornerRadius: JRRadius.radius12))
    }
}

struct JRNavigationCard: View {
    let title: String
    let subtitle: String
    let icon: JRIcon
    var iconTint = JRPalette.heritage
    var tone = JRSurfaceTone.light
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: JRSpacing.space14) {
                JRIconTile(icon: icon, tint: iconTint, foreground: JRPalette.surface)
                VStack(alignment: .leading, spacing: JRSpacing.space2) {
                    Text(title)
                        .jrTextStyle(.bodyEmphasis)
                        .foregroundStyle(tone.primary)
                    Text(subtitle)
                        .jrTextStyle(.secondary)
                        .foregroundStyle(tone.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                JRIconView(icon: .chevronRight, size: JRIconSize.large)
                    .foregroundStyle(tone.secondary)
            }
            .padding(JRSpacing.space16 + JRSpacing.space2)
            .background(tone.background, in: .rect(cornerRadius: JRRadius.radius18))
            .contentShape(.rect(cornerRadius: JRRadius.radius18))
        }
        .buttonStyle(.plain)
    }
}

struct JRInfoRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: JRSpacing.space12) {
            Text(label)
                .jrTextStyle(.secondaryMedium)
                .foregroundStyle(JRPalette.textMuted)
                .frame(width: 88, alignment: .leading)
            Text(value)
                .jrTextStyle(.bodySmall)
                .foregroundStyle(JRPalette.textBody)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, JRSpacing.space16)
        .padding(.vertical, JRSpacing.space12)
        .accessibilityElement(children: .combine)
    }
}

struct JRGlossaryCard: View {
    let term: String
    let japanese: String
    let definition: String

    var body: some View {
        VStack(alignment: .leading, spacing: JRSpacing.space6) {
            HStack(alignment: .firstTextBaseline, spacing: JRSpacing.space10) {
                Text(term)
                    .jrTextStyle(.subheadline)
                    .foregroundStyle(JRPalette.ink)
                Text(japanese)
                    .jrTextStyle(.japaneseBody)
                    .foregroundStyle(JRPalette.accentRed)
            }
            Text(definition)
                .jrTextStyle(.bodySmall)
                .foregroundStyle(JRPalette.textBody)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(JRSpacing.space16)
        .background(JRPalette.surface, in: .rect(cornerRadius: JRRadius.radius16))
        .accessibilityElement(children: .combine)
    }
}

struct JRTextCard: View {
    let paragraphs: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: JRSpacing.space12) {
            ForEach(paragraphs, id: \.self) { paragraph in
                Text(paragraph)
                    .jrTextStyle(.body)
                    .foregroundStyle(JRPalette.textBody)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(JRSpacing.space16 + JRSpacing.space2)
        .background(JRPalette.surface, in: .rect(cornerRadius: JRRadius.radius18))
    }
}

#Preview {
    VStack(spacing: 12) {
        JRListGroup {
            JRLineRow(line: .kyoto, destination: "Osaka · Kobe")
            JRInfoRow(label: "Platforms", value: "0 to 34")
        }
        JRNavigationCard(title: "Station history", subtitle: "From 1877", icon: .clock, action: {})
        JRGlossaryCard(term: "Torii", japanese: "鳥居", definition: "A shrine gate.")
    }
    .padding()
    .background(JRPalette.canvas.color)
}

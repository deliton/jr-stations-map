import SwiftUI

enum JRSurfaceTone: String, CaseIterable, Identifiable {
    case light
    case dark

    var id: String { rawValue }

    var primary: JRColorToken {
        self == .light ? JRPalette.ink : JRPalette.surface
    }

    var secondary: JRColorToken {
        self == .light ? JRPalette.textMuted : JRPalette.onDarkMuted
    }

    var background: JRColorToken {
        self == .light ? JRPalette.surface : JRPalette.ink
    }
}

struct JREyebrow: View {
    let text: String
    var tint = JRPalette.textMuted

    var body: some View {
        Text(text)
            .jrTextStyle(.eyebrow)
            .foregroundStyle(tint)
    }
}

struct JRSectionHeader: View {
    let title: String
    var trailing: String?

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .jrTextStyle(.headline)
                .foregroundStyle(JRPalette.ink)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: JRSpacing.space8)
            if let trailing {
                Text(trailing)
                    .jrTextStyle(.secondary)
                    .foregroundStyle(JRPalette.textMuted)
            }
        }
        .padding(.horizontal, JRSpacing.space4)
    }
}

enum JRTitleScale: String, CaseIterable, Identifiable {
    case station
    case sheet

    var id: String { rawValue }

    var title: JRTextStyle { self == .station ? .displayLarge : .displaySmall }
    var japanese: JRTextStyle { self == .station ? .japaneseDisplay : .japaneseTitle }
    var spacing: CGFloat { self == .station ? JRSpacing.space12 : JRSpacing.space10 }
}

struct JRBilingualTitle: View {
    let title: String
    let japanese: String
    var eyebrow: String?
    var eyebrowTint = JRPalette.textMuted
    var subtitle: String?
    var scale = JRTitleScale.station

    var body: some View {
        VStack(alignment: .leading, spacing: JRSpacing.space4) {
            if let eyebrow {
                JREyebrow(text: eyebrow, tint: eyebrowTint)
            }
            HStack(alignment: .firstTextBaseline, spacing: scale.spacing) {
                Text(title)
                    .jrTextStyle(scale.title)
                    .accessibilityAddTraits(.isHeader)
                Text(japanese)
                    .jrTextStyle(scale.japanese)
                    .environment(\.locale, Locale(identifier: "ja_JP"))
            }
            .foregroundStyle(JRPalette.ink)
            if let subtitle {
                Text(subtitle)
                    .jrTextStyle(.bodySmall)
                    .foregroundStyle(JRPalette.textStrong)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct JRLineBadge: View {
    let line: JRRailLine

    var body: some View {
        Text(line.name)
            .jrTextStyle(.badge)
            .foregroundStyle(line.onTint)
            .padding(.horizontal, JRSpacing.space10)
            .padding(.vertical, 5)
            .background(line.tint, in: .rect(cornerRadius: JRRadius.radius8))
    }
}

struct JRLineSwatch: View {
    let line: JRRailLine

    var body: some View {
        Capsule()
            .fill(line.tint)
            .frame(width: JRSpacing.space14, height: JRSpacing.space6)
            .accessibilityLabel(line.name)
    }
}

struct JRLineStripe: View {
    let line: JRRailLine

    var body: some View {
        RoundedRectangle(cornerRadius: JRRadius.radius3)
            .fill(line.tint)
            .frame(width: JRSpacing.space6, height: 36)
            .accessibilityHidden(true)
    }
}

struct JRCategoryIcon: View {
    let category: JRPlaceCategory
    var diameter = JRSize.stationDot

    var body: some View {
        JRIconView(icon: category.icon, size: diameter * 0.6)
            .foregroundStyle(category.foreground)
            .frame(width: diameter, height: diameter)
            .background(category.tint, in: .circle)
    }
}

struct JRCategoryBadge: View {
    let category: JRPlaceCategory

    var body: some View {
        HStack(spacing: JRSpacing.space6) {
            Circle()
                .fill(category.tint)
                .frame(width: 7, height: 7)
            Text(category.title)
                .jrTextStyle(.caption)
        }
        .foregroundStyle(JRPalette.surface)
        .padding(.horizontal, 9)
        .frame(height: JRSpacing.space24)
        .background(JRPalette.scrim, in: .capsule)
    }
}

struct JRPill: View {
    let text: String
    var tint = JRPalette.accentBlue

    var body: some View {
        Text(text)
            .jrTextStyle(.pill)
            .foregroundStyle(JRPalette.surface)
            .padding(.horizontal, JRSpacing.space10)
            .frame(height: JRSpacing.space24)
            .background(tint, in: .capsule)
    }
}

struct JRPhotoCounter: View {
    let index: Int
    let total: Int

    var body: some View {
        Text("\(index) / \(total)")
            .jrTextStyle(.badge)
            .foregroundStyle(JRPalette.surface)
            .padding(.horizontal, JRSpacing.space10)
            .padding(.vertical, JRSpacing.space6)
            .background(JRPalette.scrim, in: .rect(cornerRadius: JRRadius.radius10))
            .accessibilityLabel("Photo \(index) of \(total)")
    }
}

struct JRPageDots: View {
    let count: Int
    let current: Int

    var body: some View {
        HStack(spacing: JRSpacing.space6) {
            ForEach(0..<count, id: \.self) { index in
                Capsule()
                    .fill(index == current ? JRPalette.surface : JRPalette.surface.withOpacity(0.5))
                    .frame(width: index == current ? 18 : JRSpacing.space6, height: JRSpacing.space6)
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Page \(current + 1) of \(count)")
    }
}

#Preview {
    VStack(alignment: .leading, spacing: 12) {
        JRBilingualTitle(title: "Kyoto", japanese: "京都", eyebrow: "Station", subtitle: "Five JR lines")
        JRSectionHeader(title: "Nearby", trailing: "12 places")
        HStack {
            JRLineBadge(line: .kyoto)
            JRLineSwatch(line: .nara)
            JRLineStripe(line: .sagano)
            JRCategoryBadge(category: .temple)
            JRPill(text: "Now")
        }
    }
    .padding()
}

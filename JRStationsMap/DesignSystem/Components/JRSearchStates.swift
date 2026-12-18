import SwiftUI

struct JRSearchSectionHeader: View {
    let title: String
    var isLoading = false

    var body: some View {
        Text(title)
            .jrTextStyle(.eyebrow)
            .foregroundStyle(isLoading ? JRPalette.textTertiary : JRPalette.textMuted)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, JRSpacing.space16)
            .padding(.top, JRSpacing.space14)
            .padding(.bottom, JRSpacing.space4)
            .accessibilityAddTraits(.isHeader)
    }
}

struct JRRecentSearchRow: View {
    let text: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: JRSpacing.space12) {
                JRIconTile(icon: .clock, foreground: JRPalette.textStrong, side: JRSize.tile)
                Text(text)
                    .jrTextStyle(.bodyMedium)
                    .foregroundStyle(JRPalette.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                JRIconView(icon: .arrowRight, size: JRIconSize.small)
                    .foregroundStyle(JRPalette.textTertiary)
            }
            .padding(.horizontal, JRSpacing.space16)
            .padding(.vertical, JRSpacing.space10)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}

struct JRSpinner: View {
    var diameter = JRIconSize.small
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.jrPausesMotion) private var pausesMotion

    var body: some View {
        TimelineView(.animation(paused: reduceMotion || pausesMotion)) { context in
            ZStack {
                Circle()
                    .stroke(JRPalette.spinnerTrack, lineWidth: JRStroke.focus)
                Circle()
                    .trim(from: 0, to: 0.3)
                    .stroke(JRPalette.accentBlue, style: StrokeStyle(lineWidth: JRStroke.focus, lineCap: .round))
                    .rotationEffect(.degrees(JRMotion.progress(at: context.date, period: JRMotion.spin) * 360))
            }
        }
        .frame(width: diameter, height: diameter)
        .accessibilityHidden(true)
    }
}

struct JRLoadingStatus: View {
    let query: String

    var body: some View {
        HStack(spacing: JRSpacing.space8) {
            JRSpinner()
            Text("Searching for \u{201C}\(query)\u{201D}")
                .jrTextStyle(.secondaryMedium)
                .foregroundStyle(JRPalette.textMuted)
        }
        .padding(.horizontal, JRSpacing.space16)
        .padding(.vertical, JRSpacing.space10)
        .accessibilityElement(children: .combine)
    }
}

struct JRSkeletonRow: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.jrPausesMotion) private var pausesMotion

    var body: some View {
        TimelineView(.animation(paused: reduceMotion || pausesMotion)) { context in
            HStack(spacing: JRSpacing.space12) {
                RoundedRectangle(cornerRadius: JRRadius.radius12)
                    .frame(width: JRSize.tile, height: JRSize.tile)
                VStack(alignment: .leading, spacing: JRSpacing.space8) {
                    Capsule().frame(width: 150, height: JRSpacing.space12)
                    Capsule().frame(width: 96, height: JRSpacing.space8)
                }
                Spacer(minLength: 0)
            }
            .foregroundStyle(JRPalette.track)
            .opacity(JRSkeletonRow.shimmerOpacity(at: JRMotion.progress(at: context.date, period: JRMotion.shimmer)))
        }
        .padding(.horizontal, JRSpacing.space16)
        .padding(.vertical, JRSpacing.space10)
        .accessibilityHidden(true)
    }

    static func shimmerOpacity(at progress: Double) -> Double {
        0.55 + 0.45 * abs(sin(progress * .pi))
    }
}

struct JREmptyState: View {
    let query: String

    var body: some View {
        VStack(spacing: JRSpacing.space12) {
            JRIconTile(icon: .search, foreground: JRPalette.textMuted, side: JRSize.control)
            Text("No stations, lines or places match \u{201C}\(query)\u{201D}")
                .jrTextStyle(.bodyMedium)
                .foregroundStyle(JRPalette.textMuted)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, JRSpacing.space32)
        .padding(.vertical, JRSpacing.space40)
    }
}

struct JRResultsCount: View {
    let count: Int

    var body: some View {
        Text(JRResultsCount.text(for: count))
            .jrTextStyle(.secondaryMedium)
            .foregroundStyle(JRPalette.textMuted)
            .padding(.horizontal, JRSpacing.space16)
            .padding(.vertical, JRSpacing.space8)
    }

    static func text(for count: Int) -> String {
        count == 1 ? "1 result" : "\(count) results"
    }
}

#Preview {
    VStack(spacing: 0) {
        JRSearchSectionHeader(title: "Recent")
        JRRecentSearchRow(text: "Fushimi Inari", action: {})
        JRLoadingStatus(query: "Arashi")
        JRSkeletonRow()
        JREmptyState(query: "Zzz")
    }
    .background(JRPalette.surface.color)
}

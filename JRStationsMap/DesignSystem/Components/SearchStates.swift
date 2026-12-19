import SwiftUI

struct Spinner: View {
    @Environment(\.loopProgress) private var progress

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color(.accentTrack), lineWidth: 2)
            Circle()
                .trim(from: 0, to: 0.25)
                .stroke(Color(.accent), lineWidth: 2)
        }
        .padding(1)
        .frame(width: 14, height: 14)
        .rotationEffect(angle)
        .accessibilityHidden(true)
    }

    private var angle: Angle {
        .degrees(-135 + 360 * Double(progress ?? 0))
    }
}

struct SearchStatusLine: View {
    let text: String
    let isLoading: Bool

    var body: some View {
        HStack(spacing: Space.pt8) {
            if isLoading {
                Spinner()
            }
            Text(text)
                .jrTextStyle(.status)
                .foregroundStyle(Color(.textSecondary))
        }
        .padding(.top, Space.pt12)
        .padding(.horizontal, Space.pt16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    static func summary(count: Int, query: String) -> String {
        count == 1 ? "1 result for “\(query)”" : "\(count) results for “\(query)”"
    }

    static func searching(_ query: String) -> String {
        "Searching for “\(query)”…"
    }
}

struct SearchLoadingState: View {
    let query: String
    let isAnimated: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SearchStatusLine(text: SearchStatusLine.searching(query), isLoading: true)
                .spinning(isAnimated)
            SearchSectionHeader(title: "Stations", isLoading: true)
            VStack(spacing: 0) {
                SkeletonResultRow(first: 0.58, second: 0.82)
                SkeletonResultRow(first: 0.44, second: 0.52)
            }
            .shimmering(isAnimated)
        }
        .padding(.bottom, Space.pt8)
        .background(Color(.surface))
    }
}

struct SearchEmptyState: View {
    let query: String

    var body: some View {
        Text("No stations, lines or places match “\(query)”.")
            .jrTextStyle(.bodyIntro)
            .foregroundStyle(Color(.textSecondary))
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.vertical, Space.pt32)
            .padding(.horizontal, Space.pt24)
            .background(Color(.surface))
    }
}

#Preview("SearchStates · Loading", traits: .sizeThatFitsLayout) {
    PreviewPair(inset: 0) { SearchLoadingState(query: "Kyo", isAnimated: false) }
}

#Preview("SearchStates · No results", traits: .sizeThatFitsLayout) {
    PreviewPair(inset: 0) { SearchEmptyState(query: "Kyx") }
}

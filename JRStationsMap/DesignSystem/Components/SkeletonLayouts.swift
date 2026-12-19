import SwiftUI

struct SkeletonResultRow: View {
    let first: CGFloat
    let second: CGFloat

    var body: some View {
        HStack(spacing: Space.pt12) {
            SkeletonBlock(width: Size.tile, height: Size.tile, radius: Radius.pt12)
            SkeletonLines(first: first, second: second)
            SkeletonBlock(width: 38, height: 12, radius: Radius.pt6)
        }
        .padding(.vertical, Space.pt10)
        .padding(.horizontal, Space.pt16)
    }
}

struct SkeletonResults: View {
    static let widths: [(CGFloat, CGFloat)] = [
        (0.58, 0.82), (0.44, 0.52), (0.36, 0.64), (0.50, 0.34), (0.54, 0.40), (0.62, 0.70),
    ]

    var rows = 3

    var body: some View {
        VStack(spacing: 0) {
            ForEach(0..<rows, id: \.self) { index in
                let pair = Self.widths[index % Self.widths.count]
                SkeletonResultRow(first: pair.0, second: pair.1)
            }
        }
        .background(Color(.surface))
    }
}

struct SkeletonStatGrid: View {
    var body: some View {
        HStack(spacing: Space.pt8) {
            ForEach(0..<3, id: \.self) { _ in
                GeometryReader { proxy in
                    VStack(alignment: .leading, spacing: Space.pt8) {
                        SkeletonBlock(width: proxy.size.width * 0.6, height: 10, radius: 5)
                        SkeletonBlock(width: proxy.size.width * 0.5, height: 18, radius: Radius.pt6)
                    }
                }
                .frame(height: 36)
                .padding(Space.pt12)
                .background(Color(.surface), in: RoundedRectangle(cornerRadius: Radius.pt14, style: .continuous))
            }
        }
    }
}

struct SkeletonListCard: View {
    var rows = 2

    var body: some View {
        VStack(spacing: 0) {
            ForEach(0..<rows, id: \.self) { index in
                HStack(spacing: Space.pt14) {
                    SkeletonBlock(width: 6, height: 36, radius: Radius.pt3)
                    SkeletonLines(first: 0.5, second: 0.7)
                }
                .padding(.vertical, Space.pt14)
                .padding(.horizontal, Space.pt16)
                .overlay(alignment: .bottom) {
                    if index < rows - 1 {
                        Rectangle().fill(Color(.divider)).frame(height: 1)
                    }
                }
            }
        }
        .background(Color(.surface))
        .clipShape(RoundedRectangle(cornerRadius: Radius.pt18, style: .continuous))
    }
}

#Preview("Skeleton · Search results", traits: .sizeThatFitsLayout) {
    PreviewPair(inset: 0) { SkeletonResults().shimmering(false) }
}

#Preview("Skeleton · Stat tiles", traits: .sizeThatFitsLayout) {
    PreviewPair { SkeletonStatGrid().shimmering(false) }
}

#Preview("Skeleton · List group", traits: .sizeThatFitsLayout) {
    PreviewPair { SkeletonListCard().shimmering(false) }
}

#Preview("Skeleton · Shimmer frame", traits: .sizeThatFitsLayout) {
    PreviewPair(inset: 0) { SkeletonResults().environment(\.loopProgress, 0.5) }
}

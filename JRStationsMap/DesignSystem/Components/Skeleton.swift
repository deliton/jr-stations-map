import SwiftUI

struct SkeletonBlock: View {
    var width: CGFloat?
    var height: CGFloat
    var radius: CGFloat
    @Environment(\.loopProgress) private var phase

    var body: some View {
        shape
            .fill(Color(.skeletonBase))
            .overlay { highlight }
            .clipShape(shape)
            .frame(width: width, height: height)
            .accessibilityHidden(true)
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: radius, style: .continuous)
    }

    @ViewBuilder private var highlight: some View {
        if let phase {
            GeometryReader { proxy in
                LinearGradient(
                    colors: [Color(.skeletonBase), Color(.skeletonHighlight), Color(.skeletonBase)],
                    startPoint: .leading,
                    endPoint: .trailing
                )
                .frame(width: proxy.size.width * 2)
                .offset(x: proxy.size.width * (0.5 - 2 * phase))
            }
        }
    }
}

struct SkeletonLines: View {
    let first: CGFloat
    let second: CGFloat

    var body: some View {
        GeometryReader { proxy in
            VStack(alignment: .leading, spacing: Space.pt6) {
                SkeletonBlock(width: proxy.size.width * first, height: 14, radius: 7)
                SkeletonBlock(width: proxy.size.width * second, height: 10, radius: 5)
            }
        }
        .frame(height: 30)
    }
}

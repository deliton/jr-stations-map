import SwiftUI

struct HeightLimit: Layout {
    let limit: CGFloat
    var extra: CGFloat = 0

    var animatableData: CGFloat {
        get { extra }
        set { extra = newValue }
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        var size = CGSize.zero
        for view in subviews {
            size = view.sizeThatFits(limited(proposal))
        }
        return size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(at: bounds.origin, proposal: limited(proposal))
    }

    func limited(_ proposal: ProposedViewSize) -> ProposedViewSize {
        let offered = max((proposal.height ?? .infinity) - extra, 0)
        return ProposedViewSize(width: proposal.width, height: min(offered, limit))
    }
}

struct ContentHeight: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let whole = ProposedViewSize(width: proposal.width, height: nil)
        var content = CGSize.zero
        for view in subviews {
            content = view.sizeThatFits(whole)
        }
        return CGSize(width: content.width, height: min(content.height, proposal.height ?? .infinity))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(at: bounds.origin, proposal: ProposedViewSize(bounds.size))
    }
}

struct SheetScroll<Content: View>: View {
    @ViewBuilder let content: () -> Content
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        if dynamicTypeSize.isAccessibilitySize {
            ContentHeight {
                ScrollView(content: content)
                    .scrollBounceBehavior(.basedOnSize)
            }
        } else {
            content()
        }
    }
}

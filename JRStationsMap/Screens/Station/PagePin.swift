import SwiftUI

struct PageHeights: Equatable, Sendable {
    let content: CGFloat
    let view: CGFloat
}

struct PinPlan: Equatable {
    let offset: CGFloat
    let stretch: CGFloat
    let filler: CGFloat

    init(gap: CGFloat, heights: PageHeights) {
        offset = max(0, gap)
        stretch = max(0, -gap)
        filler = max(0, offset + heights.view - heights.content - stretch)
    }
}

@MainActor
@Observable
final class PagePin {
    static let tolerance: CGFloat = 0.5
    static let frame: Duration = .milliseconds(17)
    static let patience = 40

    private(set) var stretch: CGFloat = 0
    private(set) var filler: CGFloat = 0
    var scroll = ScrollPosition(edge: .top)
    @ObservationIgnored var tops: [String: CGFloat] = [:]
    @ObservationIgnored private(set) var target: CGFloat = 0
    @ObservationIgnored private var landing: String?
    @ObservationIgnored var heights = PageHeights(content: 0, view: 0)

    func claimLanding(of id: String) -> Bool {
        guard landing == id else { return false }
        landing = nil
        return true
    }

    func align(_ id: String, to anchor: CGFloat) async {
        landing = id
        guard let first = await steadyTop(of: id) else { return }
        let plan = PinPlan(gap: first - anchor, heights: heights)
        stretch = plan.stretch
        filler = plan.filler
        var next = plan.offset
        for _ in 0..<Self.patience {
            target = next
            scroll.scrollTo(y: target)
            guard let top = await steadyTop(of: id), abs(top - anchor) >= Self.tolerance else { return }
            next += top - anchor
        }
    }

    private func steadyTop(of id: String) async -> CGFloat? {
        var last: CGFloat?
        for _ in 0..<Self.patience {
            try? await Task.sleep(for: Self.frame)
            if let top = tops[id], top == last {
                return top
            }
            last = tops[id]
        }
        return last
    }
}

extension EnvironmentValues {
    @Entry var pagePin: PagePin?
    @Entry var isFrontPage = true
}

struct PinnedPage: ViewModifier {
    let pin: PagePin

    func body(content: Content) -> some View {
        content
            .scrollPosition(Bindable(pin).scroll)
            .onScrollGeometryChange(for: PageHeights.self) { geometry in
                PageHeights(content: geometry.contentSize.height, view: geometry.containerSize.height)
            } action: { _, heights in
                pin.heights = heights
            }
            .environment(\.pagePin, pin)
    }
}

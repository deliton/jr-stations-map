import SwiftUI

struct Reveal: ViewModifier {
    let order: Int
    let isAnimated: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isShown: Bool

    init(order: Int, isAnimated: Bool) {
        self.order = order
        self.isAnimated = isAnimated
        _isShown = State(initialValue: !isAnimated)
    }

    func body(content: Content) -> some View {
        content
            .opacity(isShown ? 1 : 0)
            .offset(y: isShown || reduceMotion ? 0 : 12)
            .onAppear(perform: show)
    }

    private func show() {
        guard !isShown else { return }
        withAnimation(reduceMotion ? Motion.fade : Motion.staggered(order)) {
            isShown = true
        }
    }
}

extension View {
    func reveal(order: Int = 0, isAnimated: Bool = true) -> some View {
        modifier(Reveal(order: order, isAnimated: isAnimated))
    }
}

import SwiftUI

struct LoopProgressKey: EnvironmentKey {
    static let defaultValue: CGFloat? = nil
}

extension EnvironmentValues {
    var loopProgress: CGFloat? {
        get { self[LoopProgressKey.self] }
        set { self[LoopProgressKey.self] = newValue }
    }
}

enum Motion {
    static let shimmer: Double = 1.2
    static let pulse: Double = 2.4
    static let spin: Double = 0.8
    static let restingOpacity: Double = 0.25
}

struct Looping: ViewModifier {
    let animation: Animation
    let isAnimated: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var progress: CGFloat

    init(animation: Animation, isAnimated: Bool) {
        self.animation = animation
        self.isAnimated = isAnimated
        _progress = State(initialValue: 0)
    }

    func body(content: Content) -> some View {
        content
            .environment(\.loopProgress, isAnimated && !reduceMotion ? progress : nil)
            .animation(animation.repeatForever(autoreverses: false), value: progress)
            .geometryGroup()
            .onAppear(perform: start)
    }

    private func start() {
        guard isAnimated, !reduceMotion else { return }
        progress = 1
    }
}

extension View {
    func shimmering(_ isAnimated: Bool = true) -> some View {
        modifier(Looping(animation: .easeInOut(duration: Motion.shimmer), isAnimated: isAnimated))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("読み込み中"))
    }

    func pulsing(_ isAnimated: Bool) -> some View {
        modifier(Looping(animation: .easeOut(duration: Motion.pulse), isAnimated: isAnimated))
    }

    func spinning(_ isAnimated: Bool) -> some View {
        modifier(Looping(animation: .linear(duration: Motion.spin), isAnimated: isAnimated))
    }
}

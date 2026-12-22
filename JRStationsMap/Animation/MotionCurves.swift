import SwiftUI

extension Motion {
    static let screen = Animation.spring(duration: 0.45, bounce: 0.12)
    static let snappy = Animation.spring(duration: 0.3, bounce: 0.2)
    static let follow = Animation.spring(duration: 0.35, bounce: 0)
    static let fade = Animation.easeInOut(duration: 0.25)
    static let slide = Animation.smooth(duration: 0.3)
    static let drawSeconds: Double = 1.1
    static let draw = Animation.easeInOut(duration: drawSeconds)
    static let stagger: Double = 0.05
    static let splashHold: Duration = .milliseconds(1400)

    static func respecting(_ reduceMotion: Bool, _ animation: Animation) -> Animation {
        reduceMotion ? fade : animation
    }

    static func staggered(_ order: Int) -> Animation {
        screen.delay(Double(max(0, order)) * stagger)
    }
}

extension AnyTransition {
    static var screen: AnyTransition {
        .asymmetric(insertion: .opacity.combined(with: .offset(y: 16)), removal: .opacity)
    }

    static var rise: AnyTransition {
        .move(edge: .bottom).combined(with: .opacity)
    }

    static var settle: AnyTransition {
        .opacity.combined(with: .scale(scale: 0.96))
    }
}

import Observation
import SwiftUI

enum SheetDrag: Equatable {
    case moved(CGFloat)
    case ended(CGFloat, speed: CGFloat)
    case cancelled
}

enum SheetRelease: Equatable {
    case rest
    case open
    case close
}

struct SheetActions {
    let open: (() -> Void)?
    let close: () -> Void
}

@MainActor
@Observable
final class SheetPull {
    static let flick: CGFloat = 800
    static let flickTravel: CGFloat = 24
    static let fade: CGFloat = 160
    static let tallest: CGFloat = 0.75

    private(set) var travel: CGFloat
    private(set) var isOpening = false
    var rest: CGFloat = 0
    var full: CGFloat = 0

    init(travel: CGFloat = 0) {
        self.travel = travel
    }

    var ceiling: CGFloat { full > 0 ? full * Self.tallest : .infinity }
    var room: CGFloat { max(full - rest, 0) }
    var lift: CGFloat { min(max(travel, 0), room) }
    var drop: CGFloat { min(max(-travel, 0), rest) }
    var openPoint: CGFloat { min(max(room / 3, 60), 200) }
    var closePoint: CGFloat { min(max(rest / 3, 40), 120) }
    var reveal: CGFloat { min(max((lift - openPoint) / Self.fade, 0), 1) }
    var radius: CGFloat { lift > 0 ? min(room - lift, Radius.pt24) : Radius.pt24 }

    func follow(_ drag: SheetDrag, actions: SheetActions, reduceMotion: Bool) {
        guard !isOpening else { return }
        switch drag {
        case .moved(let distance):
            travel = actions.open == nil ? min(distance, 0) : distance
        case .ended(let distance, let speed):
            finish(release(at: distance, speed: speed), actions: actions, reduceMotion: reduceMotion)
        case .cancelled:
            finish(.rest, actions: actions, reduceMotion: reduceMotion)
        }
    }

    func release(at distance: CGFloat, speed: CGFloat) -> SheetRelease {
        if distance > 0 {
            return Self.passes(distance, speed: speed, point: openPoint) ? .open : .rest
        }
        return Self.passes(-distance, speed: -speed, point: closePoint) ? .close : .rest
    }

    func reset() {
        travel = 0
        isOpening = false
    }

    private static func passes(_ distance: CGFloat, speed: CGFloat, point: CGFloat) -> Bool {
        guard speed > -flick / 2 else { return false }
        return distance >= point || (distance >= flickTravel && speed >= flick)
    }

    private func finish(_ release: SheetRelease, actions: SheetActions, reduceMotion: Bool) {
        switch (release, actions.open) {
        case (.open, let open?): fill(then: open, reduceMotion: reduceMotion)
        case (.close, _): actions.close()
        default: withAnimation(Motion.respecting(reduceMotion, Motion.follow)) { travel = 0 }
        }
    }

    private func fill(then open: @escaping () -> Void, reduceMotion: Bool) {
        isOpening = true
        guard !reduceMotion else {
            open()
            return
        }
        withAnimation(Motion.follow) {
            travel = room
        } completion: {
            open()
        }
    }
}

import MapKit
import ObjectiveC
import UIKit
import UIKit.UIGestureRecognizerSubclass

final class DragProbe: UIGestureRecognizer, UIGestureRecognizerDelegate {
    static let shared = DragProbe(target: nil, action: nil)
    static let variant = ProcessInfo.processInfo.environment["VARIANT"] ?? "base"
    static var isInstalled = false
    static var stacks = 0
    static var camera = "none"
    static var changes = 0
    var hasMoved = false

    nonisolated static func log(_ text: String) {
        NSLog("%@", "JRPROBE \(String(format: "%.3f", CACurrentMediaTime())) \(text)")
    }

    static func isMapPress(_ any: AnyObject) -> UILongPressGestureRecognizer? {
        guard let press = any as? UILongPressGestureRecognizer, press.numberOfTouchesRequired == 1 else { return nil }
        guard press.view is MKMapView || press.view?.superview is MKMapView else { return nil }
        return press
    }

    static func swizzle() {
        guard !isInstalled else { return }
        isInstalled = true
        let name = NSSelectorFromString("setEnabled:")
        guard let method = class_getInstanceMethod(UILongPressGestureRecognizer.self, name) else { return }
        typealias Setter = @convention(c) (AnyObject, Selector, Bool) -> Void
        let old = unsafeBitCast(method_getImplementation(method), to: Setter.self)
        let block: @convention(block) (AnyObject, Bool) -> Void = { me, on in
            if let press = isMapPress(me) {
                log("SET \(on ? "ON" : "off") was \(press.isEnabled) duration \(press.minimumPressDuration)")
                if on, stacks < 3 {
                    stacks += 1
                    for line in Thread.callStackSymbols.prefix(24) { log("STACK \(line.prefix(230))") }
                }
            }
            old(me, name, on)
        }
        method_setImplementation(method, imp_implementationWithBlock(block))
    }

    static func start() {
        guard shared.view == nil else { return }
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        guard let window = scenes.first?.windows.first else { return }
        swizzle()
        shared.cancelsTouchesInView = false
        shared.delaysTouchesEnded = false
        shared.delegate = shared
        window.addGestureRecognizer(shared)
        for map in MapHold.maps(in: window) {
            for view in [map as UIView] + map.subviews {
                for one in view.gestureRecognizers ?? [] {
                    log("HAS \(type(of: view)) \(type(of: one)) enabled \(one.isEnabled) \(String(describing: one).prefix(200))")
                }
            }
        }
    }

    func later(_ seconds: Double, _ moment: String) {
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(seconds))
            self.say(moment)
        }
    }

    func say(_ moment: String) {
        guard let window = view as? UIWindow else { return }
        for map in MapHold.maps(in: window) {
            let all = ([map as UIView] + map.subviews).flatMap { $0.gestureRecognizers ?? [] }
            let presses = MapHold.presses(on: map).map { "\($0.isEnabled)/\($0.minimumPressDuration)/\($0.state.rawValue)" }
            let busy = all.filter { $0.state != .possible }.map { "\(type(of: $0)):\($0.state.rawValue)" }
            Self.log("TOUCH \(moment) presses \(presses) busy \(busy) camera \(Self.camera) changes \(Self.changes)")
        }
    }

    func gestureRecognizer(
        _ first: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith second: UIGestureRecognizer
    ) -> Bool { true }
    override func canPrevent(_ other: UIGestureRecognizer) -> Bool { false }
    override func canBePrevented(by other: UIGestureRecognizer) -> Bool { false }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        hasMoved = false
        say("began")
        later(0.4, "after 0.4")
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
        guard !hasMoved, let touch = touches.first, let window = view else { return }
        let here = touch.location(in: window)
        guard here.x.isFinite else { return }
        hasMoved = true
        later(0.15, "moving")
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
        say("ended")
        state = .failed
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
        say("cancelled")
        state = .failed
    }
}

final class TouchWatch: UIGestureRecognizer {
    private let onTouch: () -> Void

    init(onTouch: @escaping () -> Void) {
        self.onTouch = onTouch
        super.init(target: nil, action: nil)
        cancelsTouchesInView = false
        delaysTouchesEnded = false
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        onTouch()
        state = .failed
    }
}

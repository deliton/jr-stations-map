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
        link = CADisplayLink(target: DragProbe.self, selector: #selector(beat))
        link?.add(to: .main, forMode: .common)
        for map in MapHold.maps(in: window) {
            for view in [map as UIView] + map.subviews {
                for one in view.gestureRecognizers ?? [] {
                    log("HAS \(type(of: view)) \(type(of: one)) enabled \(one.isEnabled) \(String(describing: one).prefix(200))")
                }
            }
        }
    }

    var moves = 0
    var last = CGPoint.zero
    var taken: [UIGestureRecognizer] = []
    static var previous: CFTimeInterval = 0
    static var link: CADisplayLink?

    @objc static func beat(_ link: CADisplayLink) {
        let now = CACurrentMediaTime()
        if previous > 0, now - previous > 0.2 { log("STALL \(String(format: "%.2f", now - previous))") }
        previous = now
    }

    func later(_ seconds: Double, _ moment: String) {
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(seconds))
            self.say(moment)
        }
    }

    func say(_ moment: String) {
        let states = taken.filter { $0.state != .possible || !$0.isEnabled }.map { one in
            let name = String(describing: type(of: one)).replacingOccurrences(of: "GestureRecognizer", with: "")
            let place = one.view.map { String(describing: type(of: $0)).prefix(24) } ?? "gone"
            return "\(name)@\(place):\(one.state.rawValue)\(one.isEnabled ? "" : "X")"
        }
        Self.log("TOUCH \(moment) moves \(moves) at \(Int(last.x)),\(Int(last.y)) camera \(Self.camera) changes \(Self.changes) \(states)")
    }

    func gestureRecognizer(
        _ first: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith second: UIGestureRecognizer
    ) -> Bool { true }
    override func canPrevent(_ other: UIGestureRecognizer) -> Bool { false }
    override func canBePrevented(by other: UIGestureRecognizer) -> Bool { false }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        moves = 0
        guard let touch = touches.first, let window = view as? UIWindow else { return }
        last = touch.location(in: window)
        taken = touch.gestureRecognizers ?? []
        var chain: [String] = []
        var one = touch.view
        while let here = one, chain.count < 6 {
            chain.append(String(describing: type(of: here)))
            one = here.superview
        }
        let age = CACurrentMediaTime() - touch.timestamp
        Self.log("TOUCH hit \(chain) age \(String(format: "%.2f", age)) touches \(event.allTouches?.count ?? 0)")
        let names = taken.map { "\(type(of: $0))".prefix(26) }
        Self.log("TOUCH has \(names.prefix(14))")
        Self.log("TOUCH has \(names.dropFirst(14))")
        for map in MapHold.maps(in: window) {
            let presses = MapHold.presses(on: map).map { "\($0.isEnabled)" }
            Self.log("TOUCH presses \(presses)")
        }
        say("began")
        let environment = ProcessInfo.processInfo.environment
        guard let stall = Double(environment["STALL"] ?? ""), stall > 0 else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { Thread.sleep(forTimeInterval: stall / 1000) }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
        guard let touch = touches.first, let window = view else { return }
        last = touch.location(in: window)
        moves += 1
        if moves <= 4 || moves % 10 == 0 {
            say("moved age \(String(format: "%.2f", CACurrentMediaTime() - touch.timestamp))")
        }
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

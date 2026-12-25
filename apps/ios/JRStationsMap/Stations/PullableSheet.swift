import SwiftUI
import UIKit

struct PullableSheet: ViewModifier {
    let full: CGFloat
    var onOpen: (() -> Void)?
    let onClose: () -> Void
    @State private var pull: SheetPull
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(
        full: CGFloat, pull: SheetPull = SheetPull(), onOpen: (() -> Void)? = nil, onClose: @escaping () -> Void
    ) {
        self.full = full
        self.onOpen = onOpen
        self.onClose = onClose
        _pull = State(initialValue: pull)
    }

    func body(content: Content) -> some View {
        HeightLimit(limit: pull.ceiling, extra: pull.drop) { content }
            .onGeometryChange(for: CGFloat.self) {
                $0.size.height
            } action: {
                pull.rest = $0
            }
            .opacity(1 - pull.reveal)
            .padding(.bottom, pull.lift)
            .background { SheetPan(onDrag: follow).ignoresSafeArea(edges: .bottom) }
            .background { ground }
            .padding(.top, -pull.lift)
            .padding(.bottom, -pull.drop)
            .onChange(of: full, initial: true) { pull.full = full }
            .onDisappear(perform: pull.reset)
    }

    func follow(_ drag: SheetDrag) {
        let actions = SheetActions(open: onOpen.map(Self.atOnce), close: onClose)
        pull.follow(drag, actions: actions, reduceMotion: reduceMotion)
    }

    static func atOnce(_ action: @escaping () -> Void) -> () -> Void {
        {
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction, action)
        }
    }

    private var ground: some View {
        shape
            .fill(Color(.surface))
            .overlay(alignment: .top) {
                if pull.lift > 0 {
                    ZStack(alignment: .top) {
                        Color(.bgPage)
                        StationSkeletonPage()
                            .frame(height: pull.full, alignment: .top)
                    }
                    .opacity(pull.reveal)
                }
            }
            .clipShape(shape)
            .ignoresSafeArea(edges: .bottom)
            .accessibilityHidden(true)
    }

    private var shape: UnevenRoundedRectangle {
        UnevenRoundedRectangle(topLeadingRadius: pull.radius, topTrailingRadius: pull.radius, style: .continuous)
    }
}

struct SheetPan: UIViewRepresentable {
    let onDrag: (SheetDrag) -> Void

    func makeCoordinator() -> SheetPanTracker {
        SheetPanTracker(onDrag: onDrag)
    }

    func makeUIView(context: Context) -> SheetPanArea {
        let area = SheetPanArea()
        area.pan.addTarget(context.coordinator, action: #selector(SheetPanTracker.track))
        area.pan.maximumNumberOfTouches = 1
        area.pan.delegate = context.coordinator
        context.coordinator.area = area
        return area
    }

    func updateUIView(_ area: SheetPanArea, context: Context) {
        context.coordinator.onDrag = onDrag
    }
}

final class SheetPanArea: UIView {
    let pan = UIPanGestureRecognizer()

    override func didMoveToWindow() {
        super.didMoveToWindow()
        pan.view?.removeGestureRecognizer(pan)
        screen?.addGestureRecognizer(pan)
    }

    private var screen: UIView? {
        guard window != nil else { return nil }
        let above = sequence(first: self as UIResponder) { $0.next }
        return above.lazy.compactMap { $0 as? UIViewController }.first?.view
    }
}

@MainActor
final class SheetPanTracker: NSObject, UIGestureRecognizerDelegate {
    static let slack: CGFloat = 10

    var onDrag: (SheetDrag) -> Void
    weak var area: UIView?
    private var start: CGFloat = 0
    private var lead: CGFloat = 0
    private weak var scroll: UIScrollView?

    init(onDrag: @escaping (SheetDrag) -> Void) {
        self.onDrag = onDrag
    }

    @objc func track(_ pan: UIPanGestureRecognizer) {
        switch pan.state {
        case .began: lead = min(max(pan.location(in: nil).y - start, -Self.slack), Self.slack)
        case .changed: onDrag(.moved(travel(pan)))
        case .ended: onDrag(.ended(travel(pan), speed: -pan.velocity(in: nil).y))
        default: onDrag(.cancelled)
        }
    }

    private func travel(_ pan: UIPanGestureRecognizer) -> CGFloat {
        start + lead - pan.location(in: nil).y
    }

    func gestureRecognizer(_ recognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        guard let area, area.bounds.contains(touch.location(in: area)) else { return false }
        if recognizer.numberOfTouches == 0 {
            start = touch.location(in: nil).y
            scroll = Self.scroll(under: touch.view)
        }
        return true
    }

    func gestureRecognizerShouldBegin(_ recognizer: UIGestureRecognizer) -> Bool {
        let velocity = (recognizer as? UIPanGestureRecognizer)?.velocity(in: nil) ?? .zero
        guard abs(velocity.y) > abs(velocity.x) else { return false }
        return scroll.map { velocity.y > 0 && $0.contentOffset.y <= -$0.adjustedContentInset.top } ?? true
    }

    func gestureRecognizer(
        _ recognizer: UIGestureRecognizer, shouldBeRequiredToFailBy other: UIGestureRecognizer
    ) -> Bool {
        other === scroll?.panGestureRecognizer
    }

    static func scroll(under view: UIView?) -> UIScrollView? {
        guard let view else { return nil }
        let scrolls = sequence(first: view) { $0.superview }.compactMap { $0 as? UIScrollView }
        return scrolls.first { scroll in
            let inset = scroll.adjustedContentInset
            return scroll.contentSize.height + inset.top + inset.bottom > scroll.bounds.height + 1
        }
    }
}

#Preview("Map · Station sheet pulled up", traits: .sizeThatFitsLayout) {
    PreviewPair(ground: .map, inset: 0) {
        MapStationSheet(selection: StationSample.nearby, trip: StationSample.trip) { _ in }
            .modifier(PullableSheet(full: 700, pull: SheetPull(travel: 120), onOpen: {}, onClose: {}))
            .padding(.top, 160)
    }
}

#Preview("Map · Station sheet turning into the station", traits: .sizeThatFitsLayout) {
    PreviewPair(ground: .map, inset: 0) {
        MapStationSheet(selection: StationSample.nearby, trip: StationSample.trip) { _ in }
            .modifier(PullableSheet(full: 700, pull: SheetPull(travel: 280), onOpen: {}, onClose: {}))
            .padding(.top, 320)
    }
}

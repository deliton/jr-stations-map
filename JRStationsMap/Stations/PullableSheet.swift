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
        content
            .onGeometryChange(for: CGFloat.self) {
                $0.size.height
            } action: {
                pull.rest = $0
            }
            .opacity(1 - pull.reveal)
            .padding(.bottom, pull.lift)
            .background { ground }
            .gesture(SheetPan(onDrag: follow))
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

struct SheetPan: UIGestureRecognizerRepresentable {
    let onDrag: (SheetDrag) -> Void

    func makeCoordinator(converter: CoordinateSpaceConverter) -> SheetPanTracker {
        SheetPanTracker(onDrag: onDrag)
    }

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let pan = UIPanGestureRecognizer(target: context.coordinator, action: #selector(SheetPanTracker.track))
        pan.maximumNumberOfTouches = 1
        pan.delegate = context.coordinator
        return pan
    }

    func updateUIGestureRecognizer(_ recognizer: UIPanGestureRecognizer, context: Context) {
        context.coordinator.onDrag = onDrag
    }
}

@MainActor
final class SheetPanTracker: NSObject, UIGestureRecognizerDelegate {
    var onDrag: (SheetDrag) -> Void

    init(onDrag: @escaping (SheetDrag) -> Void) {
        self.onDrag = onDrag
    }

    @objc func track(_ pan: UIPanGestureRecognizer) {
        switch pan.state {
        case .began: pan.setTranslation(.zero, in: nil)
        case .changed: onDrag(.moved(-pan.translation(in: nil).y))
        case .ended: onDrag(.ended(-pan.translation(in: nil).y, speed: -pan.velocity(in: nil).y))
        default: onDrag(.cancelled)
        }
    }

    func gestureRecognizerShouldBegin(_ recognizer: UIGestureRecognizer) -> Bool {
        let velocity = (recognizer as? UIPanGestureRecognizer)?.velocity(in: nil) ?? .zero
        return abs(velocity.y) > abs(velocity.x)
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

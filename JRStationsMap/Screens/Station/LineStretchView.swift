import SwiftUI

struct LineStretchView: View {
    let lineID: String
    let color: Color
    @Binding var stretch: LineStretch
    let onDepart: @MainActor (LineStop) -> Void
    let onLeave: @MainActor (LineStop) async -> Bool
    @AccessibilityFocusState private var focusedStop: Int?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isFrontPage) private var isFrontPage
    @Environment(\.stationPin) private var pin

    var body: some View {
        VStack(spacing: Space.pt10) {
            HStack(alignment: .top, spacing: Space.pt4) {
                stepButton(icon: .back, label: "前の駅", disabled: stretch.atStart, action: back)
                    .accessibilityIdentifier("station.line.\(lineID).previous")
                    .zIndex(1)
                StretchStrip(stretch: stretch, color: color, focusedStop: $focusedStop, onOpen: open)
                stepButton(icon: .chevronRight, label: "次の駅", disabled: stretch.atEnd, action: forward)
                    .accessibilityIdentifier("station.line.\(lineID).next")
                    .zIndex(1)
            }
            Text("この区間の\(stretch.position)駅目（全\(stretch.stops.count)駅）")
                .jrTextStyle(.label)
                .foregroundStyle(Color(.textSecondary))
                .accessibilityIdentifier("station.line.\(lineID).position")
        }
        .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.frame(in: .global).minY
        } action: { top in
            pin?.tops[lineID] = top
        }
        .onChange(of: isFrontPage, initial: true, land)
    }

    func back() {
        step(to: stretch.focus - 1)
    }

    func forward() {
        step(to: stretch.focus + 1)
    }

    func open(_ index: Int) {
        guard stretch.canOpen(index), let stop = stretch.stop(at: index) else { return }
        guard !stretch.isHere(index) else { return step(to: index) }
        onDepart(stop)
        move(to: index, leaving: true, isAnimated: !reduceMotion) { leave(for: stop) }
    }

    func step(to index: Int) {
        move(to: index, leaving: false, isAnimated: !reduceMotion, onArrival: settle)
    }

    func move(to index: Int, leaving: Bool, isAnimated: Bool, onArrival: @escaping () -> Void) {
        guard stretch.canMove(to: index) else { return }
        guard isAnimated else {
            stretch.depart(to: index, leaving: leaving)
            stretch.settle()
            return onArrival()
        }
        let move = stretch.moves + 1
        withAnimation(Motion.travel) {
            stretch.depart(to: index, leaving: leaving)
        } completion: {
            guard stretch.moves == move else { return }
            stretch.arrive()
            onArrival()
        }
    }

    func land() {
        guard isFrontPage else { return }
        if pin?.claimLanding(of: lineID) == true {
            focusedStop = stretch.focus
        }
        guard !stretch.isMoving, !stretch.isCentered else { return }
        withAnimation(Motion.glide.delay(Motion.dissolveSeconds)) {
            stretch.settle()
        }
    }

    private func settle() {
        withAnimation(reduceMotion ? nil : Motion.glide) {
            stretch.settle()
        }
    }

    private func leave(for stop: LineStop) {
        Task {
            guard await !onLeave(stop) else { return }
            withAnimation(Motion.respecting(reduceMotion, Motion.glide)) {
                stretch.returnHere()
            }
        }
    }

    private func stepButton(
        icon: ImageResource, label: LocalizedStringKey, disabled: Bool, action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            JRIcon(resource: icon, size: Size.iconMD)
                .foregroundStyle(Color(.ink))
                .frame(width: Size.hit, height: Size.hit)
                .background(Color(.surfaceSunken), in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .disabled(disabled)
        .opacity(disabled ? 0.4 : 1)
        .accessibilityLabel(label)
    }
}

extension Motion {
    static let dissolveSeconds = 0.24
    static let arrivalPause: Duration = .milliseconds(260)
    static let travel = Animation.easeInOut(duration: 0.36)
    static let glide = Animation.easeInOut(duration: 0.32)
    static let dissolve = Animation.easeInOut(duration: dissolveSeconds)
}

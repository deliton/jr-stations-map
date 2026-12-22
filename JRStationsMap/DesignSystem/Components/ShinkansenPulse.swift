import SwiftUI
import UIKit

extension EnvironmentValues {
    @Entry var holdsMotion = false
}

struct ShinkansenStop: ViewModifier {
    let isOn: Bool
    let tag: TagSide?
    let radius: CGFloat

    func body(content: Content) -> some View {
        content
            .background {
                if isOn {
                    ShinkansenPulse(radius: radius)
                }
            }
            .overlay {
                if isOn, let tag {
                    label(on: tag)
                }
            }
    }

    private func label(on side: TagSide) -> some View {
        let corner = ShinkansenTag.corner(radius: radius)
        return Color.clear
            .frame(width: 0, height: 0)
            .overlay(alignment: side == .right ? .bottomLeading : .bottomTrailing) { ShinkansenTag().fixedSize() }
            .offset(x: side == .right ? corner.x : -corner.x, y: corner.y)
            .allowsHitTesting(false)
    }
}

extension View {
    func shinkansenStop(_ isOn: Bool, tag: TagSide? = .right, radius: CGFloat) -> some View {
        modifier(ShinkansenStop(isOn: isOn, tag: tag, radius: radius))
    }
}

struct ShinkansenPulse: View {
    nonisolated static let gap: CGFloat = 4

    let radius: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.holdsMotion) private var holdsMotion
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let side = 2 * (radius + Self.gap)
        PulseCanvas(isMoving: !reduceMotion && !holdsMotion, isDark: colorScheme == .dark)
            .frame(width: side, height: side)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

struct PulseCanvas: UIViewRepresentable {
    let isMoving: Bool
    let isDark: Bool

    func makeUIView(context: Context) -> ShinkansenPulseView {
        ShinkansenPulseView()
    }

    func updateUIView(_ view: ShinkansenPulseView, context: Context) {
        view.show(isMoving: isMoving, isDark: isDark)
    }
}

final class ShinkansenPulseView: UIView {
    struct Rest {
        let scale: CGFloat
        let opacity: Float
        let delay: Double
    }

    static let key = "pulse"
    static let seconds = 2.0
    static let rests = [Rest(scale: 1.35, opacity: 0.55, delay: 0), Rest(scale: 1.7, opacity: 0.3, delay: 1)]

    let rings = ShinkansenPulseView.rests.map { _ in PulseRing() }
    private var isMoving = false

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        for (ring, rest) in zip(rings, Self.rests) {
            ring.opacity = rest.opacity
            layer.addSublayer(ring)
        }
    }

    required init?(coder: NSCoder) {
        nil
    }

    func show(isMoving: Bool, isDark: Bool) {
        self.isMoving = isMoving
        let traits = UITraitCollection(userInterfaceStyle: isDark ? .dark : .light)
        for ring in rings {
            ring.paint(traits)
        }
        move()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for (ring, rest) in zip(rings, Self.rests) {
            ring.fit(bounds, scale: rest.scale)
        }
        CATransaction.commit()
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        move()
    }

    private func move() {
        guard isMoving, window != nil else {
            for ring in rings {
                ring.removeAnimation(forKey: Self.key)
            }
            return
        }
        for (ring, rest) in zip(rings, Self.rests) where ring.animation(forKey: Self.key) == nil {
            ring.add(Self.pulse(delay: rest.delay), forKey: Self.key)
        }
    }

    static func pulse(delay: Double) -> CAAnimationGroup {
        let grow = CABasicAnimation(keyPath: "transform.scale")
        grow.fromValue = 1
        grow.toValue = 2
        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = 0.8
        fade.toValue = 0
        let group = CAAnimationGroup()
        group.animations = [grow, fade]
        group.duration = seconds
        group.timingFunction = CAMediaTimingFunction(name: .easeOut)
        group.loop(from: CACurrentMediaTime() - delay)
        return group
    }
}

final class PulseRing: CALayer {
    static let line: CGFloat = 2
    static let spread: CGFloat = 14
    static let glow = 0.8

    private let halo = CAGradientLayer()
    private let ring = CAShapeLayer()

    override init() {
        super.init()
        allowsGroupOpacity = false
        halo.type = .radial
        halo.startPoint = CGPoint(x: 0.5, y: 0.5)
        halo.endPoint = CGPoint(x: 1, y: 1)
        ring.fillColor = nil
        ring.lineWidth = Self.line
        addSublayer(halo)
        addSublayer(ring)
    }

    override init(layer: Any) {
        super.init(layer: layer)
    }

    required init?(coder: NSCoder) {
        nil
    }

    func paint(_ traits: UITraitCollection) {
        ring.strokeColor = UIColor(resource: .shinkansenRing).resolvedColor(with: traits).cgColor
        let glow = UIColor(resource: .shinkansenRingGlow).resolvedColor(with: traits)
        let steps = Self.fading.map { glow.withAlphaComponent($0.opacity).cgColor }
        halo.colors = [glow.withAlphaComponent(0).cgColor] + steps
    }

    func fit(_ box: CGRect, scale: CGFloat) {
        transform = CATransform3DIdentity
        bounds = CGRect(origin: .zero, size: box.size)
        position = CGPoint(x: box.midX, y: box.midY)
        transform = CATransform3DMakeScale(scale, scale, 1)
        let radius = box.width / 2
        let reach = radius + Self.spread
        halo.frame = bounds.insetBy(dx: -Self.spread, dy: -Self.spread)
        let edge = NSNumber(value: Double(radius / reach))
        halo.locations = [edge] + Self.fading.map { NSNumber(value: Double((radius + $0.distance) / reach)) }
        ring.frame = bounds
        let inset = Self.line / 2
        ring.path = CGPath(ellipseIn: bounds.insetBy(dx: inset, dy: inset), transform: nil)
    }

    static let fading: [(distance: CGFloat, opacity: CGFloat)] = (0...4).map { step in
        let distance = Double(step) / 4 * Double(spread)
        let blur = Double(spread) / 2
        let strength = step == 4 ? 0 : glow * SoftStroke.normal(-distance / blur)
        return (distance: CGFloat(distance), opacity: CGFloat(strength))
    }
}

extension CAAnimation {
    func loop(from start: CFTimeInterval) {
        beginTime = start
        repeatCount = .infinity
        isRemovedOnCompletion = false
        preferredFrameRateRange = CAFrameRateRange(minimum: 30, maximum: 60, preferred: 60)
    }
}

#Preview("Shinkansen · Stops", traits: .sizeThatFitsLayout) {
    PreviewPair(ground: .map) {
        HStack(spacing: 80) {
            StationDot(color: Color(.shinkansenBeam))
                .shinkansenStop(true, tag: nil, radius: Size.stationDot / 2)
            StationDot(color: StationDot.interchange)
                .shinkansenStop(true, radius: Size.stationDot / 2)
            InterchangeHub(lines: RailLine.kyotoStation)
                .shinkansenStop(true, radius: Size.hub / 2)
        }
        .padding(.horizontal, Space.pt40)
        .padding(.vertical, Space.pt40)
    }
}

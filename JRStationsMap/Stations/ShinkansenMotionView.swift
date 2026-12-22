import SwiftUI
import UIKit

enum ShinkansenPace: Equatable {
    case running
    case still
    case held(Double)
}

struct ShinkansenMotionLayer: View {
    let motion: ShinkansenMotion
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        GeometryReader { geometry in
            let area = geometry.frame(in: .global)
            ShinkansenCanvas(
                scene: motion.scene, drift: motion.drift, origin: area.origin,
                pace: reduceMotion ? .still : .running, isDark: colorScheme == .dark
            )
            .onChange(of: area, initial: true) { motion.fit(area) }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

struct ShinkansenCanvas: UIViewRepresentable {
    let scene: ShinkansenScene
    var drift = CGAffineTransform.identity
    var origin = CGPoint.zero
    let pace: ShinkansenPace
    let isDark: Bool

    func makeUIView(context: Context) -> ShinkansenMotionView {
        ShinkansenMotionView()
    }

    func updateUIView(_ view: ShinkansenMotionView, context: Context) {
        view.show(self)
    }
}

final class ShinkansenMotionView: UIView {
    private let stage = CALayer()
    private let shade = CAShapeLayer()
    private let started = CACurrentMediaTime()
    private(set) var strands: [ShinkansenStrand] = []
    private var canvas: ShinkansenCanvas?

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        stage.anchorPoint = .zero
        shade.fillRule = .evenOdd
        layer.addSublayer(stage)
    }

    required init?(coder: NSCoder) {
        nil
    }

    func show(_ canvas: ShinkansenCanvas) {
        let last = self.canvas
        self.canvas = canvas
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        if canvas.scene != last?.scene || canvas.isDark != last?.isDark || canvas.pace != last?.pace {
            draw(canvas)
        }
        stage.setAffineTransform(canvas.drift)
        stage.position = CGPoint(x: -canvas.origin.x, y: -canvas.origin.y)
        CATransaction.commit()
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        guard let canvas else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        strands.forEach { $0.move(at: pace(canvas), since: started) }
        CATransaction.commit()
    }

    private func pace(_ canvas: ShinkansenCanvas) -> ShinkansenPace {
        window == nil && canvas.pace == .running ? .still : canvas.pace
    }

    private func draw(_ canvas: ShinkansenCanvas) {
        let routes = canvas.scene.routes
        while strands.count > routes.count {
            strands.removeLast().layer.removeFromSuperlayer()
        }
        while strands.count < routes.count {
            let strand = ShinkansenStrand()
            stage.addSublayer(strand.layer)
            strands.append(strand)
        }
        let traits = UITraitCollection(userInterfaceStyle: canvas.isDark ? .dark : .light)
        for (strand, route) in zip(strands, routes) {
            strand.draw(route, isClose: canvas.scene.isClose, traits: traits)
            strand.move(at: pace(canvas), since: started)
        }
        cut(canvas.scene)
    }

    private func cut(_ scene: ShinkansenScene) {
        guard !scene.holes.isEmpty else {
            stage.mask = nil
            return
        }
        let margin = 2 * ShinkansenMotion.margin
        let whole = CGMutablePath()
        whole.addRect(scene.area.insetBy(dx: -margin, dy: -margin))
        whole.addPath(Self.union(scene.holes))
        shade.path = whole
        stage.mask = shade
    }

    static func union(_ holes: [ShinkansenHole]) -> CGPath {
        let path = CGMutablePath()
        for hole in holes {
            let corner = min(hole.corner, hole.box.width / 2, hole.box.height / 2)
            path.addRoundedRect(in: hole.box, cornerWidth: corner, cornerHeight: corner)
        }
        return path.normalized(using: .winding)
    }
}

@MainActor
final class ShinkansenStrand {
    static let key = "run"

    let layer = CALayer()
    let wind = ShinkansenLook.wind.map { streak in
        ShinkansenStrand.line(streak.width, opacity: streak.opacity)
    }
    let light = ShinkansenLook.runDelays.flatMap { _ in
        ShinkansenLook.beams.map { ShinkansenStrand.line($0.stroke.width, opacity: $0.stroke.opacity) }
    }
    private var distance = 0.0
    private var isClose = true

    init() {
        (wind + light).forEach(layer.addSublayer)
        for (line, streak) in zip(wind, ShinkansenLook.wind) {
            line.lineDashPattern = streak.pattern.map { NSNumber(value: $0) }
        }
    }

    static var beams: [(beam: ShinkansenLook.Beam, delay: Double)] {
        ShinkansenLook.runDelays.flatMap { delay in ShinkansenLook.beams.map { (beam: $0, delay: delay) } }
    }

    static func line(_ width: Double, opacity: Double) -> CAShapeLayer {
        let line = CAShapeLayer()
        line.fillColor = nil
        line.lineWidth = width
        line.opacity = Float(opacity)
        line.lineCap = .round
        line.lineJoin = .round
        return line
    }

    func draw(_ route: [CGPoint], isClose: Bool, traits: UITraitCollection) {
        distance = Double(ShinkansenRoute.length(route))
        for (line, streak) in zip(wind, ShinkansenLook.wind) {
            line.isHidden = !isClose
            line.path = isClose ? Self.path(ShinkansenRoute.beside(route, by: streak.offset)) : nil
            line.strokeColor = UIColor(resource: .shinkansenWind).resolvedColor(with: traits).cgColor
        }
        let path = Self.path(route)
        for (line, part) in zip(light, Self.beams) {
            line.path = path
            line.strokeColor = UIColor(resource: part.beam.color).cgColor
            line.lineDashPattern = ShinkansenRun(beam: part.beam, distance: distance).pattern
        }
        self.isClose = isClose
    }

    func move(at pace: ShinkansenPace, since start: CFTimeInterval) {
        for (line, streak) in zip(wind, ShinkansenLook.wind) {
            if pace == .running, isClose {
                blow(line, streak, since: start)
            } else {
                line.removeAnimation(forKey: Self.key)
            }
        }
        for (line, part) in zip(light, Self.beams) {
            let run = ShinkansenRun(beam: part.beam, distance: distance)
            line.isHidden = pace == .still || (part.beam.isGlow && !isClose)
            line.lineDashPhase = run.phase(at: Self.held(pace, delay: part.delay))
            if pace == .running, !line.isHidden {
                line.add(run.animation(from: start - part.delay), forKey: Self.key)
            } else {
                line.removeAnimation(forKey: Self.key)
            }
        }
    }

    private static func held(_ pace: ShinkansenPace, delay: Double) -> Double {
        guard case .held(let cycle) = pace else { return 0 }
        return (cycle + delay / ShinkansenLook.runSeconds).truncatingRemainder(dividingBy: 1)
    }

    private func blow(_ line: CAShapeLayer, _ streak: ShinkansenLook.Streak, since start: CFTimeInterval) {
        guard line.animation(forKey: Self.key) == nil else { return }
        let flow = CABasicAnimation(keyPath: "lineDashPhase")
        flow.fromValue = streak.period
        flow.toValue = 0
        flow.duration = streak.seconds
        flow.loop(from: start - streak.delay)
        line.add(flow, forKey: Self.key)
    }

    private static func path(_ points: [CGPoint]) -> CGPath {
        let path = CGMutablePath()
        path.addLines(between: points)
        return path
    }
}

struct ShinkansenRun {
    static let rest = 10.0

    let length: Double
    let distance: Double

    init(beam: ShinkansenLook.Beam, distance: Double) {
        length = beam.reach
        self.distance = distance
    }

    var end: Double { distance + Self.rest }

    var period: Double { 2 * length + end + Self.rest }

    var pattern: [NSNumber] {
        [NSNumber(value: length), NSNumber(value: period - length)]
    }

    func phase(at cycle: Double) -> Double {
        let share = min(1, cycle / ShinkansenLook.runShare)
        return period + length - (length + end) * share
    }

    func animation(from start: CFTimeInterval) -> CAKeyframeAnimation {
        let run = CAKeyframeAnimation(keyPath: "lineDashPhase")
        run.values = [phase(at: 0), phase(at: 1), phase(at: 1)]
        run.keyTimes = [0, NSNumber(value: ShinkansenLook.runShare), 1]
        run.timingFunctions = [
            CAMediaTimingFunction(controlPoints: 0.5, 0, 0.9, 0.55), CAMediaTimingFunction(name: .linear),
        ]
        run.duration = ShinkansenLook.runSeconds
        run.loop(from: start)
        return run
    }
}

struct ShinkansenSample: View {
    static let size = CGSize(width: 375, height: 170)
    static let route = [CGPoint(x: -10, y: 100), CGPoint(x: 400, y: 48)]
    static let hub = CGPoint(x: 195, y: 74)

    let pace: ShinkansenPace
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack(alignment: .topLeading) {
            ForEach(ShinkansenLook.glow, id: \.width) { glow in
                line.stroke(Color(.shinkansenGlow).opacity(glow.opacity), lineWidth: glow.width)
            }
            line.stroke(Color(.lineCasing), style: LineWeight.close.expressCasing)
            line.stroke(silver, style: LineWeight.close.expressStroke)
            ShinkansenCanvas(scene: scene, pace: pace, isDark: colorScheme == .dark)
            InterchangeHub(lines: RailLine.kyotoStation)
                .shinkansenStop(true, radius: Size.hub / 2)
                .position(Self.hub)
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .clipped()
    }

    private var line: Path {
        Path { $0.addLines(Self.route) }
    }

    private var silver: LinearGradient {
        let shares = [0, ShinkansenSilver.turn, 1]
        let stops = shares.map { Gradient.Stop(color: ShinkansenSilver.tone($0), location: $0) }
        return LinearGradient(stops: stops, startPoint: .leading, endPoint: .trailing)
    }

    private var scene: ShinkansenScene {
        let hole = CGRect(origin: Self.hub, size: .zero).insetBy(dx: -Size.hub / 2, dy: -Size.hub / 2)
        return ShinkansenScene(
            routes: [Self.route], holes: [ShinkansenHole(box: hole, corner: Size.hub / 2)],
            area: CGRect(origin: .zero, size: Self.size)
        )
    }
}

#Preview("Shinkansen · Line", traits: .sizeThatFitsLayout) {
    PreviewPair(ground: .map, inset: 0) { ShinkansenSample(pace: .held(0.42)) }
}

#Preview("Shinkansen · Line with Reduce Motion", traits: .sizeThatFitsLayout) {
    PreviewPair(ground: .map, inset: 0) { ShinkansenSample(pace: .still) }
}

import UIKit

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
    private var style: UIUserInterfaceStyle?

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

    func paint(_ traits: UITraitCollection) {
        guard traits.userInterfaceStyle != style else { return }
        style = traits.userInterfaceStyle
        let breeze = UIColor(resource: .shinkansenWind).resolvedColor(with: traits).cgColor
        for line in wind {
            line.strokeColor = breeze
        }
        for (line, part) in zip(light, Self.beams) {
            line.strokeColor = UIColor(resource: part.beam.color).cgColor
        }
    }

    func draw(_ route: [CGPoint], isClose: Bool) {
        distance = Double(ShinkansenRoute.length(route))
        let paths = isClose ? ShinkansenRoute.beside(route, by: ShinkansenLook.wind.map(\.offset)).map(Self.path) : []
        for (index, line) in wind.enumerated() {
            line.isHidden = !isClose
            line.path = isClose ? paths[index] : nil
        }
        let path = Self.path(route)
        for (line, part) in zip(light, Self.beams) {
            line.path = path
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

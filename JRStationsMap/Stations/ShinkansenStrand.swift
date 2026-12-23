import UIKit

@MainActor
final class ShinkansenStrand {
    static let key = "run"

    let wind = ShinkansenStrand.line(ShinkansenWind.width, opacity: ShinkansenWind.opacity)

    init() {
        wind.lineDashPattern = ShinkansenWind.pattern.map { NSNumber(value: $0) }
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
        wind.strokeColor = UIColor(resource: .shinkansenWind).resolvedColor(with: traits).cgColor
    }

    func draw(_ route: [CGPoint], isClose: Bool) {
        let path = CGMutablePath()
        path.addLines(between: ShinkansenRoute.beside(route, by: ShinkansenWind.offset))
        wind.path = path
        wind.isHidden = !isClose
    }

    func move(at pace: ShinkansenPace, since start: CFTimeInterval) {
        if pace == .running, !wind.isHidden {
            blow(since: start)
        } else {
            wind.removeAnimation(forKey: Self.key)
        }
    }

    private func blow(since start: CFTimeInterval) {
        guard wind.animation(forKey: Self.key) == nil else { return }
        let flow = CABasicAnimation(keyPath: "lineDashPhase")
        flow.fromValue = ShinkansenWind.period
        flow.toValue = 0
        flow.duration = ShinkansenWind.seconds
        flow.loop(from: start)
        wind.add(flow, forKey: Self.key)
    }
}

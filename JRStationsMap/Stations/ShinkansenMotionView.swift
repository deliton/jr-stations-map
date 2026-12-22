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
        for strand in strands {
            strand.move(at: pace(canvas), since: started)
        }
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

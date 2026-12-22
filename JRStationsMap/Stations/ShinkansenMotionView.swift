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
                motion: motion, origin: area.origin, pace: reduceMotion ? .still : .running,
                isDark: colorScheme == .dark
            )
            .onChange(of: area, initial: true) { motion.fit(area) }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

struct ShinkansenCanvas: UIViewRepresentable {
    var scene = ShinkansenScene()
    var motion: ShinkansenMotion?
    var origin = CGPoint.zero
    let pace: ShinkansenPace
    let isDark: Bool

    var current: ShinkansenScene { motion?.scene ?? scene }

    var drift: CGAffineTransform { motion?.drift ?? .identity }

    func makeUIView(context: Context) -> ShinkansenMotionView {
        let view = ShinkansenMotionView()
        motion?.attach(view)
        return view
    }

    func updateUIView(_ view: ShinkansenMotionView, context: Context) {
        view.show(self)
    }
}

final class ShinkansenMotionView: UIView {
    private let stage = CALayer()
    private let shade = CAShapeLayer()
    let rails = (0..<ShinkansenRail.tones).map { _ in ShinkansenStrand.line(ShinkansenLook.core, opacity: 1) }
    private let started = CACurrentMediaTime()
    private(set) var strands: [ShinkansenStrand] = []
    private var canvas: ShinkansenCanvas?
    private var drawn: ShinkansenScene?

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        stage.anchorPoint = .zero
        shade.fillRule = .evenOdd
        layer.addSublayer(stage)
        for (tone, rail) in rails.enumerated() {
            rail.strokeColor = ShinkansenRail.color(tone)
            stage.addSublayer(rail)
        }
    }

    required init?(coder: NSCoder) {
        nil
    }

    func show(_ canvas: ShinkansenCanvas) {
        if canvas.isDark != self.canvas?.isDark || canvas.pace != self.canvas?.pace {
            drawn = nil
        }
        self.canvas = canvas
        refresh()
    }

    func refresh() {
        guard let canvas else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        draw(canvas.current, canvas)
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

    private func draw(_ scene: ShinkansenScene, _ canvas: ShinkansenCanvas) {
        if scene.routes != drawn?.routes || scene.isClose != drawn?.isClose {
            draw(scene.routes, isClose: scene.isClose, canvas)
        }
        if scene.bands != drawn?.bands || scene.width != drawn?.width {
            lay(scene)
        }
        if scene.holes != drawn?.holes || scene.area != drawn?.area {
            cut(scene)
        }
        drawn = scene
    }

    private func draw(_ routes: [[CGPoint]], isClose: Bool, _ canvas: ShinkansenCanvas) {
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
            strand.paint(traits)
            strand.draw(route, isClose: isClose)
            strand.move(at: pace(canvas), since: started)
        }
    }

    private func lay(_ scene: ShinkansenScene) {
        for (tone, rail) in rails.enumerated() {
            let path = CGMutablePath()
            for stretch in scene.bands.isEmpty ? [] : scene.bands[tone] {
                path.addLines(between: stretch)
            }
            rail.path = path
            rail.lineWidth = scene.width
        }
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

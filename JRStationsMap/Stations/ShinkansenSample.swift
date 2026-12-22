import SwiftUI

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

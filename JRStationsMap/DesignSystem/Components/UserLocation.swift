import SwiftUI

struct PulseHalo: View {
    let color: ColorResource
    let fromScale: CGFloat
    let toScale: CGFloat
    let fromOpacity: Double
    @Environment(\.loopProgress) private var progress

    var body: some View {
        Circle()
            .fill(Color(color))
            .scaleEffect(scale)
            .opacity(opacity)
            .accessibilityHidden(true)
    }

    private var scale: CGFloat {
        guard let progress else { return 1 }
        return fromScale + (toScale - fromScale) * progress
    }

    private var opacity: Double {
        guard let progress else { return Motion.restingOpacity }
        return fromOpacity * (1 - Double(progress))
    }
}

struct HeadingCone: Shape {
    static let halfWidth: Double = 20.2

    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) / 2
        var path = Path()
        path.move(to: center)
        for step in 0...12 {
            let degrees = -90 - Self.halfWidth + 2 * Self.halfWidth * Double(step) / 12
            let radians = CGFloat(degrees * .pi / 180)
            path.addLine(to: CGPoint(x: center.x + radius * cos(radians), y: center.y + radius * sin(radians)))
        }
        path.closeSubpath()
        return path
    }
}

struct UserLocationMarker: View {
    var heading: Angle?
    var isAnimated = true

    var body: some View {
        ZStack {
            PulseHalo(color: .locationHalo, fromScale: 0.55, toScale: 1.9, fromOpacity: 0.55)
                .frame(width: 52, height: 52)
                .pulsing(isAnimated)
            if let heading {
                HeadingCone()
                    .fill(cone)
                    .frame(width: 112, height: 112)
                    .rotationEffect(heading)
            }
            Circle()
                .fill(Color(.onColored))
                .frame(width: 28, height: 28)
            Circle()
                .fill(Color(.accent))
                .frame(width: 20, height: 20)
            Circle()
                .fill(Color(.onColored).opacity(0.9))
                .frame(width: 8, height: 8)
        }
        .frame(width: 120, height: 120)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Your location")
    }

    private var cone: RadialGradient {
        RadialGradient(
            stops: [
                Gradient.Stop(color: Color(.accent).opacity(0.65), location: 0.15),
                Gradient.Stop(color: Color(.accent).opacity(0), location: 1),
            ],
            center: .center,
            startRadius: 0,
            endRadius: 56
        )
    }
}

#Preview("UserLocation · Heading", traits: .sizeThatFitsLayout) {
    PreviewPair(ground: .map) { UserLocationMarker(heading: .degrees(45), isAnimated: false) }
}

#Preview("UserLocation · No heading", traits: .sizeThatFitsLayout) {
    PreviewPair(ground: .map) { UserLocationMarker(isAnimated: false) }
}

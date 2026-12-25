import SwiftUI

struct SplashTrack: Shape {
    let points: [UnitPoint]

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let located = points.map { CGPoint(x: rect.minX + $0.x * rect.width, y: rect.minY + $0.y * rect.height) }
        guard let first = located.first else { return path }
        path.move(to: first)
        for point in located.dropFirst() {
            path.addLine(to: point)
        }
        return path
    }

    static let kyoto = SplashTrack(points: [
        UnitPoint(x: 0, y: 0.72), UnitPoint(x: 0.5, y: 0.5), UnitPoint(x: 1, y: 0.3),
    ])
    static let sagano = SplashTrack(points: [
        UnitPoint(x: 0.5, y: 0.5), UnitPoint(x: 0.38, y: 0.2), UnitPoint(x: 0.4, y: 0),
    ])
    static let nara = SplashTrack(points: [
        UnitPoint(x: 0.5, y: 0.5), UnitPoint(x: 0.66, y: 0.82), UnitPoint(x: 0.7, y: 1),
    ])
}

struct SplashMark: View {
    let progress: CGFloat
    static let stroke = StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round)

    var body: some View {
        ZStack {
            track(.kyoto, color: .lineKyoto)
            track(.sagano, color: .lineSagano)
            track(.nara, color: .lineNara)
            Circle()
                .fill(Color(.onDark))
                .overlay(Circle().strokeBorder(Color(.inkSurface), lineWidth: 5))
                .frame(width: 26, height: 26)
                .scaleEffect(progress)
        }
        .frame(width: 180, height: 140)
        .accessibilityHidden(true)
    }

    private func track(_ shape: SplashTrack, color: ColorResource) -> some View {
        shape.trim(from: 0, to: progress).stroke(Color(color), style: Self.stroke)
    }
}

struct SplashView: View {
    var isAnimated = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var progress: CGFloat = 0

    var body: some View {
        VStack(spacing: Space.pt24) {
            SplashMark(progress: isAnimated && !reduceMotion ? progress : 1)
            VStack(spacing: Space.pt6) {
                Text("日本駅マップ")
                    .jrTextStyle(.titlePage)
                    .foregroundStyle(Color(.onDark))
                Text("駅と歴史と、まちの物語")
                    .jrTextStyle(.subtitle)
                    .foregroundStyle(Color(.onDarkSecondary))
            }
            .reveal(order: 4, isAnimated: isAnimated)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.inkSurface))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("splash")
        .onAppear(perform: start)
    }

    private func start() {
        guard isAnimated, !reduceMotion else { return }
        withAnimation(Motion.draw) {
            progress = 1
        }
    }
}

#Preview("Splash · Drawn") {
    SplashView(isAnimated: false)
}

#Preview("Splash · Mark halfway", traits: .sizeThatFitsLayout) {
    PreviewPair(ground: .map) { SplashMark(progress: 0.5) }
}

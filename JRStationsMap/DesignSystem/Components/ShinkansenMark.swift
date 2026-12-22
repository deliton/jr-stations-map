import SwiftUI

struct ShinkansenTrain: View {
    nonisolated static let art = CGSize(width: 46, height: 16)

    let hull: Color
    let window: Color
    let size: CGSize

    var body: some View {
        Canvas { context, canvas in
            let scale = min(canvas.width / Self.art.width, canvas.height / Self.art.height)
            context.translateBy(
                x: (canvas.width - Self.art.width * scale) / 2, y: (canvas.height - Self.art.height * scale) / 2)
            context.scaleBy(x: scale, y: scale)
            context.stroke(Self.speed, with: .color(hull), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
            context.fill(Self.coach, with: .color(hull))
            context.fill(Self.windows, with: .color(window))
            context.stroke(Self.stripe, with: .color(Color(.shinkansenStripe)), lineWidth: 1.4)
        }
        .frame(width: size.width, height: size.height)
        .accessibilityHidden(true)
    }

    nonisolated static let speed = Path { path in
        for (start, end, height) in [(0.0, 5.0, 4.5), (1.5, 6, 8), (0, 5, 11.5)] {
            path.move(to: CGPoint(x: start, y: height))
            path.addLine(to: CGPoint(x: end, y: height))
        }
    }

    nonisolated static let coach = Path { path in
        path.move(to: CGPoint(x: 8, y: 4))
        path.addCurve(
            to: CGPoint(x: 9, y: 3), control1: CGPoint(x: 8, y: 3.4), control2: CGPoint(x: 8.4, y: 3))
        path.addLine(to: CGPoint(x: 23, y: 3))
        path.addCurve(
            to: CGPoint(x: 45, y: 12.2), control1: CGPoint(x: 29, y: 3), control2: CGPoint(x: 36, y: 7.5))
        path.addLine(to: CGPoint(x: 45, y: 13))
        path.addLine(to: CGPoint(x: 9, y: 13))
        path.addCurve(
            to: CGPoint(x: 8, y: 12), control1: CGPoint(x: 8.4, y: 13), control2: CGPoint(x: 8, y: 12.6))
        path.closeSubpath()
    }

    nonisolated static let windows = Path { path in
        for left in [11, 15.4, 19.8] {
            path.addRect(CGRect(x: left, y: 5.2, width: 2.6, height: 2.2))
        }
        path.move(to: CGPoint(x: 26, y: 5.2))
        path.addLine(to: CGPoint(x: 28.2, y: 5.2))
        path.addCurve(
            to: CGPoint(x: 35.2, y: 9), control1: CGPoint(x: 30.8, y: 5.8), control2: CGPoint(x: 33.2, y: 7.4))
        path.addLine(to: CGPoint(x: 26, y: 9))
        path.closeSubpath()
    }

    nonisolated static let stripe = Path { path in
        path.move(to: CGPoint(x: 8, y: 10.4))
        path.addLine(to: CGPoint(x: 38, y: 10.4))
    }
}

struct ShinkansenTag: View {
    nonisolated static let size = CGSize(width: 76, height: 26)
    nonisolated static let edge: CGFloat = 2

    var body: some View {
        HStack(spacing: Space.pt3) {
            ShinkansenTrain(
                hull: Color(.lineCasing), window: Color(.onColored), size: CGSize(width: 26, height: 9))
            Text(verbatim: "新幹線")
                .jrTextStyle(.jpTag)
                .foregroundStyle(Color(.lineCasing))
        }
        .fixedSize()
        .padding(.leading, Space.pt5)
        .padding(.trailing, 7)
        .frame(height: Self.size.height - 2 * Self.edge)
        .background(
            LinearGradient(
                colors: [Color(.shinkansenBright), Color(.onColored)], startPoint: .leading, endPoint: .trailing),
            in: RoundedRectangle(cornerRadius: Radius.pt11 - Self.edge)
        )
        .padding(Self.edge)
        .background(Color(.lineCasing), in: RoundedRectangle(cornerRadius: Radius.pt11))
        .shadow(color: Color(.shinkansenTagGlow).opacity(0.9), radius: 6)
        .dynamicTypeSize(.large)
        .accessibilityHidden(true)
    }

    nonisolated static func corner(radius: CGFloat) -> CGPoint {
        let share = radius / (Size.hub / 2)
        return CGPoint(x: 5 * share, y: -14 * share)
    }

    nonisolated static func box(radius: CGFloat, on side: TagSide = .right) -> CGRect {
        let place = corner(radius: radius)
        let left = side == .right ? place.x : -place.x - size.width
        return CGRect(x: left, y: place.y - size.height, width: size.width, height: size.height)
    }
}

struct ShinkansenBadge: View {
    let name: String

    var body: some View {
        HStack(spacing: Space.pt6) {
            ShinkansenTrain(
                hull: Color(.onColored), window: Color(.shinkansenNavy), size: CGSize(width: 28, height: 10))
            Text(name)
                .jrTextStyle(.label)
                .foregroundStyle(Color(.onColored))
        }
        .padding(.vertical, Space.pt5 + 1)
        .padding(.horizontal, Space.pt10 + 1)
        .background(
            LinearGradient(
                colors: [Color(.lineCasing), Color(.shinkansenNavy)], startPoint: .leading, endPoint: .trailing),
            in: shape
        )
        .overlay(shape.strokeBorder(Color(.shinkansenBeam), lineWidth: 1))
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Radius.pt8, style: .continuous)
    }
}

#Preview("Shinkansen · Tag and badge", traits: .sizeThatFitsLayout) {
    PreviewPair(ground: .map) {
        VStack(alignment: .leading, spacing: Space.pt16) {
            HStack(spacing: Space.pt20) {
                ShinkansenTag()
                LineBadge(line: .shinkansen)
            }
            HStack(spacing: Space.pt20) {
                ShinkansenTrain(
                    hull: Color(.lineCasing), window: Color(.onColored), size: CGSize(width: 138, height: 48)
                )
                .padding(Space.pt6)
                .background(Color(.shinkansenBright))
                ShinkansenTrain(
                    hull: Color(.onColored), window: Color(.shinkansenNavy), size: CGSize(width: 138, height: 48)
                )
                .padding(Space.pt6)
                .background(Color(.lineCasing))
            }
        }
    }
}

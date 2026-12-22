import SwiftUI

struct TraceCard: Layout {
    let area: TraceArea

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        TraceFrame(area: area, width: proposal.replacingUnspecifiedDimensions().width).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for subview in subviews {
            subview.place(at: bounds.origin, proposal: ProposedViewSize(bounds.size))
        }
    }
}

struct LineTraceView: View {
    let trace: LineTrace
    let area: TraceArea
    let color: Color
    let beadColor: Color
    let name: String
    @Environment(\.locale) private var locale

    var body: some View {
        TraceCard(area: area) {
            Canvas { context, size in
                let frame = TraceFrame(area: area, width: size.width)
                let sketch = TraceSketch(trace: trace, frame: frame)
                drawLines(of: sketch, in: context)
                drawDots(of: sketch, in: context)
                drawNames(of: sketch, size: size, in: context)
            }
        }
        .background(Color(.mapBg))
        .clipShape(RoundedRectangle(cornerRadius: Radius.pt18, style: .continuous))
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .accessibilityElement()
        .accessibilityLabel(Text("\(name)の路線図"))
        .accessibilityIdentifier("line.trace")
    }

    private func drawLines(of sketch: TraceSketch, in context: GraphicsContext) {
        let network = Path { path in
            for line in sketch.nearby {
                path.addLines(line)
            }
        }
        context.stroke(network, with: .color(Color(.mapLabel).opacity(0.13)), style: Self.stroke(1.5))
        let curves = sketch.paths.map(TraceCurve.path)
        for curve in curves {
            context.stroke(curve, with: .color(Color(.mapBg)), style: Self.stroke(TraceSketch.lineWidth + 4))
        }
        for curve in curves {
            context.stroke(curve, with: .color(color), style: Self.stroke(TraceSketch.lineWidth))
        }
    }

    private func drawDots(of sketch: TraceSketch, in context: GraphicsContext) {
        if let radius = sketch.dotRadius {
            for dot in sketch.dots {
                context.fill(Self.dot(at: dot, radius: radius), with: .color(beadColor))
            }
        }
        for mark in sketch.marks {
            let ring = Self.dot(at: mark.point, radius: mark.radius)
            context.fill(ring, with: .color(.white))
            context.stroke(ring, with: .color(color), lineWidth: TraceSketch.ringWidth)
        }
    }

    private func drawNames(of sketch: TraceSketch, size: CGSize, in context: GraphicsContext) {
        let texts = sketch.marks.map { mark in
            Text(verbatim: StopName.short(mark.name.resolved(for: locale)))
                .font((mark.isMain ? JRTextStyle.mapStation : JRTextStyle.smallLabel).font)
        }
        let labels = TraceLabels(
            size: size,
            line: sketch.paths.flatMap { TraceCurve.samples(along: $0, every: 3) },
            rings: sketch.marks.map(\.ring)
        )
        let sizes = zip(texts, sketch.marks).map { text, mark in
            (size: context.resolve(text).measure(in: size), isMain: mark.isMain)
        }
        for (text, box) in zip(texts, labels.place(sizes)) {
            guard let box else { continue }
            let halo = context.resolve(text.foregroundStyle(Color(.mapBg)))
            for offset in Self.haloOffsets {
                context.draw(halo, in: box.offsetBy(dx: offset.width, dy: offset.height))
            }
            context.draw(context.resolve(text.foregroundStyle(Color(.onDark))), in: box)
        }
    }

    static let haloOffsets: [CGSize] = stride(from: 0.0, to: 2 * .pi, by: .pi / 4).map { angle in
        CGSize(width: cos(angle) * 2, height: sin(angle) * 2)
    }

    static func stroke(_ width: CGFloat) -> StrokeStyle {
        StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round)
    }

    static func dot(at point: CGPoint, radius: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2))
    }
}

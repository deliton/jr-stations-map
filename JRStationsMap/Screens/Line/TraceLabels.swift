import CoreGraphics

struct TraceLabels {
    static let edge = CGSize(width: 8, height: 3)
    static let clearance = CGSize(width: 2, height: 1)
    static let ringGap: CGFloat = 4
    static let farGap: CGFloat = 18
    static let branchLimit: CGFloat = 8

    let size: CGSize
    let line: [CGPoint]
    let rings: [CGRect]

    static func candidates(for text: CGSize, around ring: CGRect, in size: CGSize) -> [CGRect] {
        let middle = ring.midY - text.height / 2
        let sides = [ring.maxX + ringGap, ring.minX - ringGap - text.width].map { CGPoint(x: $0, y: middle) }
        let columns = [ring.midX - text.width / 2, ring.midX + 3, ring.midX - 3 - text.width]
        let limit = max(edge.width, size.width - edge.width - text.width)
        let stacked = [ringGap - 1, farGap].flatMap { gap in
            columns.flatMap { column in
                [ring.minY - gap - text.height, ring.maxY + gap].map { row in
                    CGPoint(x: min(max(column, edge.width), limit), y: row)
                }
            }
        }
        return (sides + stacked).map { CGRect(origin: $0, size: text) }
    }

    func cost(_ box: CGRect, avoiding taken: [CGRect]) -> CGFloat {
        let inside = CGRect(origin: .zero, size: size).insetBy(dx: Self.edge.width - 1, dy: Self.edge.height)
        let reach = box.insetBy(dx: -Self.clearance.width, dy: -Self.clearance.height)
        let covered = line.filter(reach.contains).count
        let clashes = taken.filter(box.intersects).count
        return CGFloat(covered + clashes * 200 + (inside.contains(box) ? 0 : 400))
    }

    func place(_ texts: [(size: CGSize, isMain: Bool)]) -> [CGRect?] {
        var placed: [CGRect] = []
        return texts.indices.map { index in
            let others = rings.indices.filter { $0 != index }.map { rings[$0] } + placed
            let choices = Self.candidates(for: texts[index].size, around: rings[index], in: size)
            let ranked = choices.enumerated().map { rank, box in
                (cost: cost(box, avoiding: others) + CGFloat(rank) * 0.5, box: box)
            }
            guard let best = ranked.min(by: { $0.cost < $1.cost }) else { return nil }
            guard texts[index].isMain || best.cost < Self.branchLimit else { return nil }
            placed.append(best.box)
            return best.box
        }
    }
}

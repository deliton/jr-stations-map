import SwiftUI

struct FlowLayout: Layout {
    var spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(subviews, width: proposal.width ?? .infinity)
        let width = rows.map(\.width).max() ?? 0
        let height = rows.map(\.height).reduce(0, +) + spacing * CGFloat(max(rows.count - 1, 0))
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var cursorY = bounds.minY
        for row in arrange(subviews, width: bounds.width) {
            var cursorX = bounds.minX
            for item in row.items {
                let origin = CGPoint(x: cursorX, y: cursorY + row.ascent - item.baseline)
                subviews[item.index].place(at: origin, proposal: ProposedViewSize(item.size))
                cursorX += item.size.width + spacing
            }
            cursorY += row.height + spacing
        }
    }

    private func arrange(_ subviews: Subviews, width: CGFloat) -> [FlowRow] {
        var rows: [FlowRow] = []
        var current = FlowRow()
        let proposal = ProposedViewSize(width: width.isFinite ? width : nil, height: nil)
        for index in subviews.indices {
            let dimensions = subviews[index].dimensions(in: proposal)
            let item = FlowItem(
                index: index,
                size: CGSize(width: dimensions.width, height: dimensions.height),
                baseline: dimensions[.firstTextBaseline]
            )
            if !current.items.isEmpty && current.width + spacing + item.size.width > width {
                rows.append(current)
                current = FlowRow()
            }
            current.add(item, spacing: spacing)
        }
        if !current.items.isEmpty {
            rows.append(current)
        }
        return rows
    }
}

struct FlowItem {
    let index: Int
    let size: CGSize
    let baseline: CGFloat
}

struct FlowRow {
    var items: [FlowItem] = []
    var width: CGFloat = 0
    var ascent: CGFloat = 0
    var descent: CGFloat = 0

    var height: CGFloat { ascent + descent }

    mutating func add(_ item: FlowItem, spacing: CGFloat) {
        width += (items.isEmpty ? 0 : spacing) + item.size.width
        ascent = max(ascent, item.baseline)
        descent = max(descent, item.size.height - item.baseline)
        items.append(item)
    }
}

import SwiftUI

struct Segment: Identifiable {
    let id: String
    let title: LocalizedStringKey

    static var overview: Segment { Segment(id: "overview", title: "概要") }
    static var history: Segment { Segment(id: "history", title: "歴史") }
    static var explore: Segment { Segment(id: "explore", title: "周辺") }

    static var stationSections: [Segment] { [.overview, .history, .explore] }
}

struct SegmentedControl: View {
    let options: [Segment]
    @Binding var selection: String
    var motion = Motion.slide
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let slide = reduceMotion ? nil : motion
        HStack(spacing: Space.pt6) {
            ForEach(options) { option in
                SegmentedControlSegment(option: option, slide: slide, selection: $selection)
            }
        }
        .background {
            if let index = options.firstIndex(where: { $0.id == selection }) {
                SegmentHighlight(position: CGFloat(index), count: options.count)
                    .fill(Color(.primaryFill))
                    .animation(slide, value: index)
            }
        }
        .padding(Space.pt4)
        .background(Color(.surfaceSunken), in: RoundedRectangle(cornerRadius: Radius.pt14, style: .continuous))
        .geometryGroup()
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isTabBar)
    }
}

struct SegmentHighlight: Shape {
    var position: CGFloat
    let count: Int

    var animatableData: CGFloat {
        get { position }
        set { position = newValue }
    }

    func path(in rect: CGRect) -> Path {
        let width = (rect.width - Space.pt6 * CGFloat(count - 1)) / CGFloat(count)
        let start = rect.minX + position * (width + Space.pt6)
        let frame = CGRect(x: start, y: rect.minY, width: width, height: rect.height)
        return Path(roundedRect: frame, cornerRadius: Radius.pt11, style: .continuous)
    }
}

struct SegmentedControlSegment: View {
    let option: Segment
    let slide: Animation?
    @Binding var selection: String

    var body: some View {
        let isActive = option.id == selection
        Button(action: select) {
            Text(option.title)
                .jrTextStyle(.segment)
                .foregroundStyle(Color(isActive ? .onPrimary : .textLabel))
                .animation(slide, value: isActive)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity)
                .frame(minHeight: Size.hit)
                .contentShape(RoundedRectangle(cornerRadius: Radius.pt11, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isActive ? .isSelected : [])
    }

    func select() {
        selection = option.id
    }
}

#Preview("SegmentedControl · Station sections", traits: .sizeThatFitsLayout) {
    PreviewPair { SegmentedControl(options: Segment.stationSections, selection: .constant("overview")) }
}

#Preview("SegmentedControl · Middle selected", traits: .sizeThatFitsLayout) {
    PreviewPair { SegmentedControl(options: Segment.stationSections, selection: .constant("history")) }
}

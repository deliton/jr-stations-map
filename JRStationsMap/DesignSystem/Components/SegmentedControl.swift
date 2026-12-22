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

    var body: some View {
        HStack(spacing: Space.pt6) {
            ForEach(options) { option in
                SegmentedControlSegment(option: option, selection: $selection)
            }
        }
        .padding(Space.pt4)
        .background(Color(.surfaceSunken), in: RoundedRectangle(cornerRadius: Radius.pt14, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isTabBar)
    }

}

struct SegmentedControlSegment: View {
    let option: Segment
    @Binding var selection: String

    var body: some View {
        let isActive = option.id == selection
        let shape = RoundedRectangle(cornerRadius: Radius.pt11, style: .continuous)
        return Button(action: select) {
            Text(option.title)
                .jrTextStyle(.segment)
                .foregroundStyle(Color(isActive ? .onPrimary : .textLabel))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity)
                .frame(minHeight: Size.hit)
                .background(isActive ? Color(.primaryFill) : Color.clear, in: shape)
                .contentShape(shape)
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

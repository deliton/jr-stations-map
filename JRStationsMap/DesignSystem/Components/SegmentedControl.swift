import SwiftUI

struct SegmentedControl: View {
    let options: [String]
    @Binding var selection: String

    var body: some View {
        HStack(spacing: Space.pt6) {
            ForEach(options, id: \.self) { option in
                SegmentedControlSegment(option: option, selection: $selection)
            }
        }
        .padding(Space.pt4)
        .background(Color(.surfaceSunken), in: RoundedRectangle(cornerRadius: Radius.pt14, style: .continuous))
    }

}

struct SegmentedControlSegment: View {
    let option: String
    @Binding var selection: String

    var body: some View {
        let isActive = option == selection
        let shape = RoundedRectangle(cornerRadius: Radius.pt11, style: .continuous)
        return Button(action: select) {
            Text(option)
                .jrTextStyle(.segment)
                .foregroundStyle(Color(isActive ? .onPrimary : .textLabel))
                .frame(maxWidth: .infinity)
                .frame(height: Size.hit)
                .background(isActive ? Color(.primaryFill) : Color.clear, in: shape)
                .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isActive ? .isSelected : [])
    }

    func select() {
        selection = option
    }
}

#Preview("SegmentedControl · Station sections", traits: .sizeThatFitsLayout) {
    PreviewPair { SegmentedControl(options: ["Overview", "History", "Explore"], selection: .constant("Overview")) }
}

#Preview("SegmentedControl · Middle selected", traits: .sizeThatFitsLayout) {
    PreviewPair { SegmentedControl(options: ["Overview", "History", "Explore"], selection: .constant("History")) }
}

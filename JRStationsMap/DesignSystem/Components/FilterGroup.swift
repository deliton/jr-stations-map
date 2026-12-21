import SwiftUI

enum PlaceFilter: CaseIterable, Identifiable {
    case all
    case temple
    case view
    case museum
    case food

    var id: Self { self }

    var title: LocalizedStringKey {
        switch self {
        case .all: "すべて"
        case .temple: "史跡"
        case .view: "展望"
        case .museum: "博物館"
        case .food: "グルメ"
        }
    }

    func matches(_ category: PlaceCategory) -> Bool {
        switch (self, category) {
        case (.all, _): true
        case (.temple, .temple), (.temple, .shrine), (.temple, .castle), (.temple, .garden): true
        case (.view, .view), (.museum, .museum), (.food, .food): true
        default: false
        }
    }

    var icon: ImageResource {
        switch self {
        case .all: .grid
        case .temple: .toriiAlt
        case .view: .eye
        case .museum: .museum
        case .food: .food
        }
    }
}

struct FilterGroup: View {
    var filters = PlaceFilter.allCases
    @Binding var selection: PlaceFilter

    var body: some View {
        HStack(spacing: Space.pt4) {
            ForEach(filters) { filter in
                FilterGroupButton(filter: filter, selection: $selection)
            }
        }
        .padding(Space.pt4)
        .background(Color(.surface), in: RoundedRectangle(cornerRadius: Radius.pt16, style: .continuous))
    }
}

struct FilterGroupButton: View {
    let filter: PlaceFilter
    @Binding var selection: PlaceFilter

    var body: some View {
        Button(action: select) {
            VStack(spacing: Space.pt3) {
                JRIcon(resource: filter.icon, size: Size.icon)
                Text(filter.title)
                    .jrTextStyle(.smallLabel)
                    .lineLimit(1)
            }
            .foregroundStyle(Color(isSelected ? .onPrimary : .textLabel))
            .frame(maxWidth: .infinity)
            .frame(height: Size.filter)
            .background(Color(.primaryFill).opacity(isSelected ? 1 : 0), in: shape)
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("filter.\(filter)")
    }

    private var isSelected: Bool { filter == selection }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Radius.pt12, style: .continuous)
    }

    func select() {
        selection = filter
    }
}

#Preview("FilterGroup · All", traits: .sizeThatFitsLayout) {
    PreviewPair { FilterGroup(selection: .constant(.all)) }
}

#Preview("FilterGroup · Temple", traits: .sizeThatFitsLayout) {
    PreviewPair { FilterGroup(selection: .constant(.temple)) }
}

#Preview("FilterGroup · Some categories", traits: .sizeThatFitsLayout) {
    PreviewPair { FilterGroup(filters: [.all, .temple, .food], selection: .constant(.food)) }
}

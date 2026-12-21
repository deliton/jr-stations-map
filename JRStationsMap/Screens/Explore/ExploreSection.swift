import SwiftUI

struct ExploreSection: View {
    let catalog: ExploreCatalog
    let onOpen: (Route) -> Void
    @State private var filter: PlaceFilter

    init(places: [PlaceSummary], filter: PlaceFilter = .all, onOpen: @escaping (Route) -> Void) {
        catalog = ExploreCatalog(places: places)
        self.onOpen = onOpen
        _filter = State(initialValue: filter)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.pt16) {
            Text("周辺の見どころ")
                .jrTextStyle(.heading)
                .foregroundStyle(Color(.ink))
                .accessibilityAddTraits(.isHeader)
                .padding(.horizontal, Space.pt4)
            if catalog.places.isEmpty {
                ExploreEmpty()
            } else {
                if !catalog.filters.isEmpty {
                    FilterGroup(filters: catalog.filters, selection: $filter)
                }
                PlaceGrid(places: catalog.places(for: filter), onSelect: open)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("explore")
    }

    func open(_ place: Place) {
        onOpen(.place(place.id))
    }
}

struct ExploreEmpty: View {
    var body: some View {
        Text("この駅の近くの見どころはまだありません。")
            .jrTextStyle(.body)
            .foregroundStyle(Color(.textSecondary))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Space.pt20)
            .background(Color(.surface), in: RoundedRectangle(cornerRadius: Radius.pt18, style: .continuous))
            .accessibilityIdentifier("explore.empty")
    }
}

#Preview("Explore · Kyoto") {
    ExplorePreview { _ in }
}

#Preview("Explore · Food") {
    ExplorePreview(filter: .food) { _ in }
}

#Preview("Explore · Japanese") {
    ExplorePreview(filter: .temple) { _ in }.japanese()
}

#Preview("Explore · One category and empty") {
    ScrollView {
        VStack(spacing: Space.pt24) {
            ExploreSection(places: ExploreSample.oneCategory) { _ in }
            ExploreSection(places: []) { _ in }
        }
        .padding(Space.pt16)
    }
    .background(Color(.bgPage))
}

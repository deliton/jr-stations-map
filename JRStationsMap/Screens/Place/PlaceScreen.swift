import SwiftUI

struct PlaceScreen: View {
    let id: String
    var isAnimated = true
    @Environment(\.stationStore) private var store

    var body: some View {
        LoadingView(
            load: { [store, id] in try await store?.place(id: id) },
            isAnimated: isAnimated,
            content: { PlaceShell(place: $0) },
            placeholder: { StationSkeleton() }
        )
        .background(Color(.bgPage))
        .screenChrome()
    }
}

struct PlaceShell: View {
    let place: PlaceDetail
    @Environment(Router.self) private var router

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.pt16) {
                CachedPhoto(photo: place.photos.first)
                    .aspectRatio(4 / 3, contentMode: .fit)
                TitleBlock(
                    eyebrow: place.city ?? place.name,
                    name: place.name,
                    subtitle: place.formalName.map { LocalizedText(japanese: $0, english: $0) } ?? place.name,
                    style: .place
                )
                TextCard(paragraphs: [place.summary, place.history].compactMap { $0 })
                    .padding(.horizontal, Space.pt16)
                ForEach(place.stations) { link in
                    PlaceStationButton(link: link, onOpen: router.open)
                        .padding(.horizontal, Space.pt16)
                }
            }
            .padding(.bottom, Space.pt40)
        }
        .ignoresSafeArea(edges: .top)
        .accessibilityIdentifier("place.\(place.id)")
    }
}

struct PlaceStationButton: View {
    let link: PlaceStation
    let onOpen: (Route) -> Void
    @Environment(\.locale) private var locale

    var body: some View {
        JRButton(title: "最寄り駅", icon: .train, kind: .secondary, action: select)
            .accessibilityValue(Text(link.station.name.resolved(for: locale)))
            .accessibilityIdentifier("place.station.\(link.station.id)")
    }

    func select() {
        onOpen(.station(link.station.id))
    }
}

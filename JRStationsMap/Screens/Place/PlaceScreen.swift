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
    @Environment(\.openURL) private var openURL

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
                if let website = place.website {
                    PlaceWebsiteButton(url: website, onOpen: openURL.callAsFunction)
                        .padding(.horizontal, Space.pt16)
                }
                CreditsButton(kind: .chip, onOpen: router.open)
                    .padding(.horizontal, Space.pt16)
                    .accessibilityIdentifier("place.credits")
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

struct PlaceWebsiteButton: View {
    let url: URL
    let onOpen: (URL) -> Void

    var body: some View {
        JRButton(title: "公式サイト", icon: .arrowRight, kind: .secondary, action: select)
            .accessibilityHint(Text(url.absoluteString))
            .accessibilityIdentifier("place.website")
    }

    func select() {
        onOpen(url)
    }
}

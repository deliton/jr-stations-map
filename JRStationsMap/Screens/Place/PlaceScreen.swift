import SwiftUI

struct PlaceScreen: View {
    let id: String
    var isAnimated = true
    @Environment(\.stationStore) private var store

    var body: some View {
        LoadingView(
            load: { [store, id] in try await PlaceContent.load(id: id, from: store) },
            isAnimated: isAnimated,
            content: { PlaceOverview(content: $0, isAnimated: isAnimated) },
            placeholder: { StationSkeleton() }
        )
        .background(Color(.bgPage))
        .screenChrome()
    }
}

struct PlaceOverview: View {
    let content: PlaceContent
    var isAnimated = true
    var showsMap = true
    @Environment(Router.self) private var router
    @Environment(\.openURL) private var openURL
    @Environment(\.locale) private var locale

    private var place: PlaceDetail { content.place }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.pt16) {
                PlacePhotoCarousel(photos: place.photos)
                TitleBlock(
                    eyebrow: PlaceFacts.eyebrow(for: place),
                    name: place.name,
                    subtitle: PlaceFacts.subtitle(for: place),
                    style: .place
                )
                .reveal(order: 1, isAnimated: isAnimated)
                details
                    .padding(.horizontal, Space.pt16)
                    .reveal(order: 2, isAnimated: isAnimated)
            }
            .padding(.bottom, Space.pt40)
        }
        .background(Color(.bgPage))
        .ignoresSafeArea(edges: .top)
        .accessibilityIdentifier("place.\(place.id)")
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: Space.pt24) {
            VStack(alignment: .leading, spacing: Space.pt16) {
                PlaceActions(mapsURL: PlaceFacts.mapsURL(for: place), website: place.website, onOpen: open)
                stats
            }
            PlaceStory(place: place)
            goodToKnow
            PlaceStationsSection(stations: content.stations, onOpen: router.open)
            if showsMap {
                PlaceMapCard(place: place, stations: content.stations)
            }
            CreditsButton(kind: .chip, onOpen: router.open)
                .accessibilityIdentifier("place.credits")
        }
    }

    @ViewBuilder private var stats: some View {
        let stats = PlaceFacts.stats(for: content, locale: locale)
        if !stats.isEmpty {
            StatGrid(stats: stats)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("place.stats")
        }
    }

    @ViewBuilder private var goodToKnow: some View {
        let rows = PlaceFacts.goodToKnow(for: content)
        if !rows.isEmpty {
            PlaceSection(title: "知っておきたいこと", id: "goodToKnow") {
                KeyValueList(rows: rows)
            }
        }
    }

    func open(_ url: URL) {
        openURL(url)
    }
}

#Preview("Place · Overview") {
    PlaceOverview(content: PlaceSample.toji, isAnimated: false, showsMap: false)
        .environment(Router())
}

#Preview("Place · Few details") {
    PlaceOverview(content: PlaceSample.bare, isAnimated: false, showsMap: false)
        .environment(Router())
}

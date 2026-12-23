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
    let isAnimated: Bool
    let showsMap: Bool
    @Environment(Router.self) private var router
    @Environment(\.openURL) private var openURL

    init(content: PlaceContent, isAnimated: Bool = true, showsMap: Bool = true) {
        self.content = content
        self.isAnimated = isAnimated
        self.showsMap = showsMap
    }

    private var place: PlaceDetail { content.place }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.pt16) {
                PlacePhotoCarousel(photos: place.photos, emptyIcon: PlaceKind(place.category).icon)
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
                PlaceActions(
                    mapsURL: PlaceFacts.mapsURL(for: place), website: place.website, onOpen: openURL.callAsFunction)
                stats
            }
            PlaceStory(place: place)
            PlaceGoodToKnow(content: content)
            PlaceStationsSection(stations: content.stations, onOpen: router.open)
            if showsMap {
                PlaceMapCard(place: place, stations: content.stations)
            }
            CreditsFooter(credits: place.credits)
        }
    }

    @ViewBuilder private var stats: some View {
        let stats = PlaceFacts.stats(for: content)
        if !stats.isEmpty {
            StatGrid(stats: stats)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("place.stats")
        }
    }
}

#Preview("Place · Overview") {
    PlaceOverview(content: PlaceSample.toji, isAnimated: false, showsMap: false)
        .environment(Router())
}

#Preview("Place · Sections", traits: .sizeThatFitsLayout) {
    PreviewPair {
        VStack(alignment: .leading, spacing: Space.pt24) {
            PlaceStory(place: PlaceSample.place)
            PlaceGoodToKnow(content: PlaceSample.toji)
            PlaceStationsSection(stations: PlaceSample.toji.stations) { _ in }
            CreditsFooter(credits: PlaceSample.place.credits)
        }
    }
}

#Preview("Place · Few details") {
    PlaceOverview(content: PlaceSample.bare, isAnimated: false, showsMap: false)
        .environment(Router())
}

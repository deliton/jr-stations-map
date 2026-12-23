import SwiftUI

struct AppNavigation: View {
    @Bindable var router: Router
    let recents: RecentSearchStore

    var body: some View {
        NavigationStack(path: $router.path) {
            HomeScreen()
                .navigationDestination(for: Route.self, destination: RouteScreen.init)
        }
        .fullScreenCover(isPresented: $router.isSearching) {
            SearchScreen(recents: recents)
                .environment(router)
        }
        .environment(router)
    }
}

struct RouteScreen: View {
    let route: Route

    var body: some View {
        switch route {
        case .station(let id): StationScreen(id: id)
        case .nearby(let id): StationScreen(id: id, section: Segment.explore.id)
        case .place(let id): PlaceScreen(id: id)
        case .line(let id): LineScreen(id: id)
        case .credits: CreditsScreen()
        }
    }
}

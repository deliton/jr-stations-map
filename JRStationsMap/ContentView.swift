import SwiftUI

struct ContentView: View {
    @State private var map = StationMapModel.bundled()
    @Environment(\.stationStore) private var store
    @Environment(LocationModel.self) private var location: LocationModel?
    @Environment(Router.self) private var router

    var body: some View {
        MapHomeView(map: map, store: store, location: location, openStation: router.openStation)
    }
}

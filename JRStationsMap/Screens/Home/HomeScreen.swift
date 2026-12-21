import SwiftUI

struct HomeScreen: View {
    @Environment(Router.self) private var router

    var body: some View {
        ContentView()
            .safeAreaInset(edge: .top) {
                SearchBar(action: router.search)
                    .padding(.horizontal, Space.pt16)
                    .padding(.top, Space.pt8)
                    .accessibilityIdentifier("home.search")
            }
            .toolbar(.hidden, for: .navigationBar)
    }
}

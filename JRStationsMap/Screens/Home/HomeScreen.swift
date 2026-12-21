import SwiftUI

struct HomeScreen: View {
    @Environment(Router.self) private var router

    var body: some View {
        ContentView()
            .safeAreaInset(edge: .top) {
                HStack(spacing: Space.pt8) {
                    SearchBar(action: router.search)
                        .accessibilityIdentifier("home.search")
                    CreditsButton(kind: .small, onOpen: router.open)
                        .accessibilityIdentifier("home.credits")
                }
                .padding(.horizontal, Space.pt16)
                .padding(.top, Space.pt8)
            }
            .toolbar(.hidden, for: .navigationBar)
    }
}

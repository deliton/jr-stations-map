import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "tram.fill")
                .imageScale(.large)
                .foregroundStyle(.tint)
                .accessibilityLabel("Train")
                .accessibilityIdentifier("home.icon")
            Text("JR Stations")
                .font(.title2.bold())
                .accessibilityIdentifier("home.title")
        }
        .padding()
    }
}

#Preview {
    ContentView()
}

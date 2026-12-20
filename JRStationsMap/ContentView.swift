import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "tram.fill")
                .imageScale(.large)
                .foregroundStyle(.tint)
                .accessibilityLabel(Text("電車"))
                .accessibilityIdentifier("home.icon")
            Text("JR駅マップ")
                .font(.title2.bold())
                .accessibilityIdentifier("home.title")
        }
        .padding()
    }
}

#Preview {
    ContentView()
}

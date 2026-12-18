import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "tram.fill")
                .imageScale(.large)
                .foregroundStyle(.tint)
            Text("JR Stations")
                .font(.title2.bold())
        }
        .padding()
    }
}

#Preview {
    ContentView()
}

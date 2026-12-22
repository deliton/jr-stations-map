import SwiftUI
import UIKit

struct CachedPhoto: View {
    let photo: Photo?
    @Environment(\.photoStore) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var image: UIImage?

    var body: some View {
        ZStack {
            PhotoPlaceholder()
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .accessibilityHidden(true)
                    .transition(.opacity)
            }
        }
        .clipped()
        .accessibilityIdentifier("photo")
        .task(id: photo?.url) { await load() }
    }

    private func load() async {
        guard let url = photo?.url, let store, let data = try? await store.data(for: url),
            let loaded = UIImage(data: data)
        else { return }
        let decoded = await loaded.byPreparingForDisplay() ?? loaded
        guard !Task.isCancelled else { return }
        withAnimation(Motion.respecting(reduceMotion, Motion.fade)) {
            image = decoded
        }
    }
}

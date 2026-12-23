import SwiftUI
import UIKit

struct LoadedPhotosKey: EnvironmentKey {
    static let defaultValue: [URL: UIImage] = [:]
}

extension EnvironmentValues {
    var loadedPhotos: [URL: UIImage] {
        get { self[LoadedPhotosKey.self] }
        set { self[LoadedPhotosKey.self] = newValue }
    }
}

struct CachedPhoto: View {
    let photo: Photo?
    @Environment(\.photoStore) private var store
    @Environment(\.loadedPhotos) private var loadedPhotos
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var image: UIImage?

    var body: some View {
        PhotoPlaceholder()
            .overlay {
                if let image = image ?? photo.flatMap({ loadedPhotos[$0.url] }) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .allowsHitTesting(false)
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
            let loaded = await UIImage(data: data)?.byPreparingForDisplay(), !Task.isCancelled
        else { return }
        withAnimation(Motion.respecting(reduceMotion, Motion.fade)) {
            image = loaded
        }
    }
}

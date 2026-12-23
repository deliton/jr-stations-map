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
    let fallback: EmptyPhoto
    @Environment(\.photoStore) private var store
    @Environment(\.loadedPhotos) private var loadedPhotos
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(PhotoRetry.self) private var retry: PhotoRetry?
    @State private var loader: PhotoLoader

    init(photo: Photo?, fallback: EmptyPhoto) {
        self.photo = photo
        self.fallback = fallback
        _loader = State(initialValue: PhotoLoader())
    }

    var body: some View {
        PhotoPlaceholder()
            .overlay {
                if let image = loader.image ?? photo.flatMap({ loadedPhotos[$0.url] }) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                        .transition(.opacity)
                } else if loader.hasFailed {
                    fallback.transition(.opacity)
                }
            }
            .clipped()
            .accessibilityIdentifier("photo")
            .task(id: attempt) {
                await loader.load(
                    photo?.url, from: store, animation: Motion.respecting(reduceMotion, Motion.fade))
            }
    }

    private var attempt: String {
        "\(retry?.round ?? 0) \(photo?.url.absoluteString ?? "")"
    }
}

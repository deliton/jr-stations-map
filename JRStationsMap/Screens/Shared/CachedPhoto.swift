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

struct PhotoRequest: Hashable {
    let url: URL?
    let round: Int
}

struct CachedPhoto: View {
    let photo: Photo?
    let fallback: EmptyPhoto
    @Environment(\.photoStore) private var store
    @Environment(\.loadedPhotos) private var loadedPhotos
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(PhotoRetry.self) private var retry: PhotoRetry?
    @State private var loader = PhotoLoader()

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
            .task(id: PhotoRequest(url: photo?.url, round: retry?.round ?? 0)) {
                await loader.load(
                    photo?.url, from: store, animation: Motion.respecting(reduceMotion, Motion.fade))
            }
    }
}

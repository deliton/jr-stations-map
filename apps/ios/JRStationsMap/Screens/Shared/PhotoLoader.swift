import Observation
import SwiftUI
import UIKit

@MainActor
@Observable
final class PhotoLoader {
    private(set) var image: UIImage?
    private(set) var hasFailed = false
    @ObservationIgnored private var shown: URL?

    func load(_ url: URL?, from store: PhotoStore?, animation: Animation? = nil) async {
        guard let url, let store, url != shown else { return }
        let loaded = await Self.picture(url, from: store)
        guard !Task.isCancelled else { return }
        shown = loaded == nil ? nil : url
        withAnimation(animation) {
            image = loaded
            hasFailed = loaded == nil
        }
    }

    private static func picture(_ url: URL, from store: PhotoStore) async -> UIImage? {
        guard let data = try? await store.data(for: url) else { return nil }
        return await UIImage(data: data)?.byPreparingForDisplay()
    }
}

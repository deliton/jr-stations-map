import SwiftUI

struct StationPhotoHero: View {
    let photos: [Photo]
    @State private var current: Int

    init(photos: [Photo]) {
        self.photos = photos
        _current = State(initialValue: 0)
    }

    var body: some View {
        PhotoPages(photos: photos, selection: $current)
            .frame(height: 260)
            .frame(maxWidth: .infinity)
            .clipped()
            .overlay(alignment: .bottomTrailing) {
                if photos.count > 1 {
                    PhotoCounter(index: current + 1, total: photos.count)
                        .padding(Space.pt16)
                        .accessibilityHidden(true)
                }
            }
    }
}

import SwiftUI

struct StationPhotoHero: View {
    let photos: [Photo]
    let stretch: CGFloat
    @State private var current: Int

    init(photos: [Photo], stretch: CGFloat = 0) {
        self.photos = photos
        self.stretch = stretch
        _current = State(initialValue: 0)
    }

    var body: some View {
        PhotoPages(photos: photos, selection: $current, icon: .train)
            .frame(height: 260 + stretch)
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

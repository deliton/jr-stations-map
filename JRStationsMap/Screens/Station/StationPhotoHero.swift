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
        VStack(alignment: .leading, spacing: Space.pt8) {
            PhotoPages(photos: photos, selection: $current)
                .frame(height: 260 + stretch)
                .frame(maxWidth: .infinity)
                .clipped()
                .overlay(alignment: .bottomTrailing) {
                    if photos.count > 1 {
                        PhotoCounter(index: current + 1, total: photos.count)
                            .padding(Space.pt16)
                    }
                }
            if let photo = shown {
                PhotoCredit(photo: photo)
                    .padding(.horizontal, Space.pt16)
            }
        }
    }

    private var shown: Photo? {
        photos.indices.contains(current) ? photos[current] : nil
    }
}

struct PhotoCredit: View {
    let photo: Photo

    var body: some View {
        FlowLayout(spacing: Space.pt6) {
            Text("写真：\(photo.author)")
            if let source = photo.sourceURL {
                Link(photo.license, destination: source).underline()
            } else {
                Text(photo.license)
            }
            Text(verbatim: "Wikimedia Commons")
        }
        .jrTextStyle(.smallLabel)
        .foregroundStyle(Color(.textSecondary))
        .tint(Color(.textSecondary))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("station.photoCredit")
    }
}

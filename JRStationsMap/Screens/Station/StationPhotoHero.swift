import SwiftUI

struct StationPhotoHero: View {
    let photos: [Photo]
    @State private var current: Int

    init(photos: [Photo]) {
        self.photos = photos
        _current = State(initialValue: 0)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.pt8) {
            hero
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
            if let photo = shown {
                PhotoCredit(photo: photo)
                    .padding(.horizontal, Space.pt16)
            }
        }
    }

    private var shown: Photo? {
        photos.indices.contains(current) ? photos[current] : nil
    }

    @ViewBuilder private var hero: some View {
        if photos.count > 1 {
            TabView(selection: $current) {
                ForEach(Array(photos.enumerated()), id: \.element.id) { index, photo in
                    CachedPhoto(photo: photo)
                        .accessibilityElement()
                        .accessibilityLabel(Text("写真\(index + 1)枚目（全\(photos.count)枚）"))
                        .accessibilityAddTraits(.isImage)
                        .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
        } else {
            CachedPhoto(photo: photos.first)
        }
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

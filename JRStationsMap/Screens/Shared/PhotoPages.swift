import SwiftUI

struct PhotoPages: View {
    let photos: [Photo]
    @Binding var selection: Int
    let icon: ImageResource

    var body: some View {
        if photos.count > 1 {
            TabView(selection: $selection) {
                ForEach(Array(photos.enumerated()), id: \.element.id) { index, photo in
                    CachedPhoto(photo: photo, fallback: fallback)
                        .accessibilityElement()
                        .accessibilityLabel(Text("写真\(index + 1)枚目（全\(photos.count)枚）"))
                        .accessibilityAddTraits(.isImage)
                        .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
        } else {
            CachedPhoto(photo: photos.first, fallback: fallback)
        }
    }

    private var fallback: EmptyPhoto {
        EmptyPhoto(icon: icon, size: Size.emptyPhotoIcon)
    }
}

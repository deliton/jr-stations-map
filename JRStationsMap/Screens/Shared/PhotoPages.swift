import SwiftUI

struct PhotoPages: View {
    let photos: [Photo]
    @Binding var selection: Int

    var body: some View {
        Color.clear.overlay { pages }
    }

    @ViewBuilder private var pages: some View {
        if photos.count > 1 {
            TabView(selection: $selection) {
                ForEach(Array(photos.enumerated()), id: \.element.id) { index, photo in
                    CachedPhoto(photo: photo).tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
        } else {
            CachedPhoto(photo: photos.first)
        }
    }
}

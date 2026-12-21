import SwiftUI

struct PhotoPager: Hashable {
    let count: Int
    private(set) var index: Int

    init(count: Int, index: Int = 0) {
        self.count = count
        self.index = Self.clamped(index, count: count)
    }

    static func clamped(_ index: Int, count: Int) -> Int {
        min(max(index, 0), max(count - 1, 0))
    }

    mutating func select(_ target: Int) {
        index = Self.clamped(target, count: count)
    }

    mutating func next() {
        select(index + 1)
    }

    mutating func previous() {
        select(index - 1)
    }
}

struct PlacePhotoCarousel: View {
    let photos: [Photo]
    @State private var pager: PhotoPager
    @Environment(\.locale) private var locale

    init(photos: [Photo], selected: Int = 0) {
        self.photos = photos
        _pager = State(initialValue: PhotoPager(count: photos.count, index: selected))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.pt12) {
            PhotoPages(photos: photos, selection: pageBinding)
                .aspectRatio(4 / 3, contentMode: .fit)
                .frame(maxWidth: .infinity)
                .clipped()
                .overlay(alignment: .bottom) {
                    if photos.count > 1 {
                        PagerDots(count: photos.count, current: pager.index)
                            .padding(.bottom, Space.pt14)
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(label))
                .accessibilityAdjustableAction(adjust)
                .accessibilityIdentifier("place.photos")
            if photos.count > 1 {
                PlacePhotoThumbs(photos: photos, selection: pageBinding)
                    .padding(.horizontal, Space.pt16)
            }
            if let photo = shown {
                PhotoCredit(photo: photo)
                    .padding(.horizontal, Space.pt16)
            }
        }
    }

    private var shown: Photo? {
        photos.indices.contains(pager.index) ? photos[pager.index] : nil
    }

    private var label: String {
        shown?.caption?.resolved(for: locale) ?? String(localized: "写真")
    }

    var pageBinding: Binding<Int> {
        Binding(get: { pager.index }, set: { pager.select($0) })
    }

    func adjust(_ direction: AccessibilityAdjustmentDirection) {
        if direction == .increment {
            pager.next()
        } else {
            pager.previous()
        }
    }

}

struct PlacePhotoThumbs: View {
    let photos: [Photo]
    @Binding var selection: Int

    var body: some View {
        HStack(spacing: Space.pt8) {
            ForEach(Array(photos.enumerated()), id: \.element.id) { index, photo in
                PlacePhotoThumb(photo: photo, index: index, total: photos.count, selection: $selection)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct PlacePhotoThumb: View {
    let photo: Photo
    let index: Int
    let total: Int
    @Binding var selection: Int

    var body: some View {
        Button(action: select) {
            CachedPhoto(photo: photo)
                .aspectRatio(4 / 3, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: Radius.pt10, style: .continuous))
                .selectionRing(isSelected)
                .frame(maxWidth: 82)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("写真\(index + 1)枚目（全\(total)枚）"))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("place.photo.\(index)")
    }

    private var isSelected: Bool { index == selection }

    func select() {
        selection = index
    }
}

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
    let emptyIcon: ImageResource
    @State private var pager: PhotoPager
    @Environment(\.locale) private var locale

    init(photos: [Photo], emptyIcon: ImageResource = .temple, selected: Int = 0) {
        self.photos = photos
        self.emptyIcon = emptyIcon
        _pager = State(initialValue: PhotoPager(count: photos.count, index: selected))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.pt12) {
            pages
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
                .contentShape(.accessibility, Rectangle())
            if photos.count > 1 {
                PlacePhotoThumbs(photos: photos, icon: emptyIcon, selection: pageBinding)
            }
        }
    }

    @ViewBuilder private var pages: some View {
        if photos.isEmpty {
            EmptyPhoto(icon: emptyIcon, size: Size.emptyPhotoIcon)
        } else {
            PhotoPages(photos: photos, selection: pageBinding, icon: emptyIcon)
        }
    }

    private var shown: Photo? {
        photos.indices.contains(pager.index) ? photos[pager.index] : nil
    }

    var label: String {
        if photos.isEmpty { return String(localized: "写真はありません") }
        return shown?.caption?.resolved(for: locale) ?? String(localized: "写真")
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
    let icon: ImageResource
    @Binding var selection: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ScrollViewReader { row in
            ScrollView(.horizontal) {
                HStack(spacing: Space.pt8) {
                    ForEach(Array(photos.enumerated()), id: \.element.id) { index, photo in
                        PlacePhotoThumb(
                            photo: photo, icon: icon, index: index, total: photos.count, selection: $selection
                        )
                        .id(index)
                    }
                }
                .padding(.horizontal, Space.pt16)
            }
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
            .scrollClipDisabled()
            .onAppear { row.scrollTo(selection, anchor: .center) }
            .onChange(of: selection) { _, index in
                withAnimation(Motion.respecting(reduceMotion, Motion.snappy)) {
                    row.scrollTo(index, anchor: .center)
                }
            }
        }
    }
}

struct PlacePhotoThumb: View {
    let photo: Photo
    let icon: ImageResource
    let index: Int
    let total: Int
    @Binding var selection: Int

    static let size = CGSize(width: 82, height: 61.5)

    var body: some View {
        Button(action: select) {
            CachedPhoto(photo: photo, fallback: EmptyPhoto(icon: icon, size: Size.iconLG))
                .frame(width: Self.size.width, height: Self.size.height)
                .clipShape(RoundedRectangle(cornerRadius: Radius.pt10, style: .continuous))
                .selectionRing(isSelected)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("写真\(index + 1)枚目（全\(total)枚）"))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("place.photo.\(index)")
        .contentShape(.accessibility, Rectangle())
    }

    private var isSelected: Bool { index == selection }

    func select() {
        selection = index
    }
}

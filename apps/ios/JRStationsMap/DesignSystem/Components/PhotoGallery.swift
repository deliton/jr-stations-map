import SwiftUI

struct PhotoCounter: View {
    let index: Int
    let total: Int

    var body: some View {
        Text(verbatim: "\(index) / \(total)")
            .jrTextStyle(.label)
            .foregroundStyle(Color(.onDark))
            .padding(.vertical, Space.pt6)
            .padding(.horizontal, Space.pt10)
            .background(
                Color(.chromeOverlayStrong), in: RoundedRectangle(cornerRadius: Radius.pt10, style: .continuous)
            )
            .accessibilityLabel(Text("写真\(index)枚目（全\(total)枚）"))
    }
}

struct PagerDots: View {
    let count: Int
    let current: Int

    var body: some View {
        HStack(spacing: Space.pt6) {
            ForEach(0..<count, id: \.self) { index in
                RoundedRectangle(cornerRadius: Radius.pt3, style: .continuous)
                    .fill(Color(index == current ? .pagerActive : .pagerInactive))
                    .frame(width: index == current ? 18 : 6, height: 6)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(current + 1)ページ目（全\(count)ページ）"))
    }
}

enum PhotoHeroStyle {
    case station
    case place
}

struct PhotoHero: View {
    let style: PhotoHeroStyle
    let current: Int
    let count: Int
    let onBack: () -> Void

    var body: some View {
        sized
            .overlay(alignment: .topLeading) {
                JRIconButton(icon: .back, label: "戻る", kind: .floating, action: onBack)
                    .padding(Space.pt16)
            }
            .overlay(alignment: .topTrailing) {
                PhotoCounter(index: current + 1, total: count)
                    .padding(Space.pt16)
            }
            .overlay(alignment: .bottom) {
                PagerDots(count: count, current: current)
                    .padding(.bottom, Space.pt14)
            }
            .clipped()
    }

    @ViewBuilder private var sized: some View {
        switch style {
        case .station:
            PhotoPlaceholder().frame(height: 260)
        case .place:
            PhotoPlaceholder().aspectRatio(4 / 3, contentMode: .fit)
        }
    }
}

struct PhotoThumb: Hashable {
    let caption: LocalizedText
    let icon: ImageResource

    static let kyotoStation: [PhotoThumb] = [
        PhotoThumb(caption: LocalizedText(japanese: "吹き抜け", english: "Atrium"), icon: .atrium),
        PhotoThumb(caption: LocalizedText(japanese: "大階段", english: "Staircase"), icon: .staircase),
        PhotoThumb(caption: LocalizedText(japanese: "ホーム", english: "Platforms"), icon: .platforms),
        PhotoThumb(caption: LocalizedText(japanese: "夜景", english: "Night view"), icon: .moon),
    ]
}

struct SelectionRing: ViewModifier {
    let isSelected: Bool

    func body(content: Content) -> some View {
        content.overlay {
            RoundedRectangle(cornerRadius: Radius.pt12, style: .continuous)
                .strokeBorder(Color(.ink), lineWidth: 2)
                .padding(-2)
                .opacity(isSelected ? 1 : 0)
        }
    }
}

extension View {
    func selectionRing(_ isSelected: Bool) -> some View {
        modifier(SelectionRing(isSelected: isSelected))
    }
}

struct PhotoThumbnail: View {
    let thumb: PhotoThumb
    let index: Int
    @Binding var selection: Int
    @Environment(\.locale) private var locale

    var body: some View {
        Button(action: select) {
            VStack(alignment: .leading, spacing: Space.pt5) {
                PhotoPlaceholder()
                    .aspectRatio(4 / 3, contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: Radius.pt10, style: .continuous))
                    .selectionRing(isSelected)
                HStack(spacing: Space.pt5) {
                    JRIcon(resource: thumb.icon, size: Size.iconXS)
                    Text(thumb.caption.resolved(for: locale))
                        .jrTextStyle(.smallLabel)
                        .lineLimit(1)
                }
                .foregroundStyle(Color(.textLabel))
            }
            .frame(width: 82)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var isSelected: Bool { index == selection }

    func select() {
        selection = index
    }
}

struct PhotoGallery: View {
    let style: PhotoHeroStyle
    let thumbs: [PhotoThumb]
    @Binding var current: Int
    let onBack: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.pt12) {
            PhotoHero(style: style, current: current, count: thumbs.count, onBack: onBack)
            HStack(spacing: Space.pt8) {
                ForEach(Array(thumbs.enumerated()), id: \.element) { index, thumb in
                    PhotoThumbnail(thumb: thumb, index: index, selection: $current)
                }
            }
            .padding(.horizontal, Space.pt16)
        }
        .padding(.bottom, Space.pt16)
    }
}

#Preview("PhotoGallery · Station", traits: .sizeThatFitsLayout) {
    PreviewPair(inset: 0) {
        PhotoGallery(style: .station, thumbs: PhotoThumb.kyotoStation, current: .constant(0)) {}
    }
}

#Preview("PhotoGallery · Place", traits: .sizeThatFitsLayout) {
    PreviewPair(inset: 0) {
        PhotoGallery(style: .place, thumbs: PhotoThumb.kyotoStation, current: .constant(2)) {}
    }
}

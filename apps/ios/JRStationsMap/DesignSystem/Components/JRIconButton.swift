import SwiftUI

struct JRIconButtonKind {
    let size: CGFloat
    let radius: CGFloat
    let iconSize: CGFloat
    let background: ColorResource?
    let foreground: ColorResource

    static let floating = JRIconButtonKind(
        size: Size.hit, radius: Radius.pt14, iconSize: Size.iconLG, background: .floating, foreground: .onFloating
    )
    static let fab = JRIconButtonKind(
        size: Size.fab, radius: Radius.pt14, iconSize: Size.iconLG, background: .floating, foreground: .accent
    )
    static let square = JRIconButtonKind(
        size: Size.buttonLarge, radius: Radius.pt14, iconSize: Size.icon, background: .surface, foreground: .ink
    )
    static let plain = JRIconButtonKind(
        size: Size.hit, radius: Radius.pt12, iconSize: Size.iconLG, background: nil, foreground: .ink
    )
    static let dark = JRIconButtonKind(
        size: Size.hit, radius: Radius.pt14, iconSize: Size.iconLG, background: .chromeButton, foreground: .onDark
    )
}

struct JRIconButton: View {
    let icon: ImageResource
    let label: LocalizedStringKey
    let kind: JRIconButtonKind
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            JRIcon(resource: icon, size: kind.iconSize)
                .foregroundStyle(Color(kind.foreground))
                .frame(width: kind.size, height: kind.size)
                .background(background)
                .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: kind.radius, style: .continuous)
    }

    @ViewBuilder private var background: some View {
        if let fill = kind.background {
            shape.fill(Color(fill))
        }
    }
}

#Preview("IconButton · Over map", traits: .sizeThatFitsLayout) {
    PreviewPair(ground: .map) { IconButtonPreview.overMap {} }
}

#Preview("IconButton · On content", traits: .sizeThatFitsLayout) {
    PreviewPair { IconButtonPreview.onContent {} }
}

#Preview("IconButton · Dark header", traits: .sizeThatFitsLayout) {
    PreviewPair(ground: .ink) { JRIconButton(icon: .back, label: "戻る", kind: .dark) {} }
}

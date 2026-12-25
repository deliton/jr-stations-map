import SwiftUI

struct NavCardStyle {
    let background: ColorResource
    let title: ColorResource
    let subtitle: ColorResource
    let tile: ColorResource
    let tileIcon: ColorResource
    let chevron: ColorResource

    static let dark = NavCardStyle(
        background: .inkSurface, title: .onDark, subtitle: .onDarkMuted,
        tile: .history, tileIcon: .onColored, chevron: .onDark
    )
    static let light = NavCardStyle(
        background: .surface, title: .ink, subtitle: .textSecondary,
        tile: .sights, tileIcon: .onSights, chevron: .ink
    )
}

struct NavCard: View {
    let title: LocalizedStringKey
    let subtitle: LocalizedStringKey
    let icon: ImageResource
    let style: NavCardStyle
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Space.pt14) {
                JRIcon(resource: icon, size: Size.iconLG)
                    .foregroundStyle(Color(style.tileIcon))
                    .frame(width: Size.tileLarge, height: Size.tileLarge)
                    .background(Color(style.tile), in: RoundedRectangle(cornerRadius: Radius.pt12, style: .continuous))
                VStack(alignment: .leading, spacing: Space.pt2) {
                    Text(title)
                        .jrTextStyle(.button)
                        .foregroundStyle(Color(style.title))
                    Text(subtitle)
                        .jrTextStyle(.caption)
                        .foregroundStyle(Color(style.subtitle))
                }
                Spacer(minLength: 0)
                JRIcon(resource: .chevronRight, size: Size.iconMD)
                    .foregroundStyle(Color(style.chevron))
            }
            .padding(Space.pt18)
            .background(Color(style.background), in: RoundedRectangle(cornerRadius: Radius.pt18, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: Radius.pt18, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

#Preview("NavCard · History", traits: .sizeThatFitsLayout) {
    PreviewPair { NavCardPreview.history {} }
}

#Preview("NavCard · Nearby", traits: .sizeThatFitsLayout) {
    PreviewPair { NavCardPreview.nearby {} }
}

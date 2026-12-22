import SwiftUI

struct JRButtonKind {
    let height: CGFloat
    let radius: CGFloat
    let padding: CGFloat
    let gap: CGFloat
    let iconSize: CGFloat
    let text: JRTextStyle
    let background: ColorResource?
    let foreground: ColorResource
    var iconTint: ColorResource?
    var border: ColorResource?
    var fillsWidth = true

    static let primary = JRButtonKind(
        height: Size.button, radius: Radius.pt14, padding: Space.pt20, gap: Space.pt8, iconSize: Size.iconMD,
        text: .button, background: .primaryFill, foreground: .onPrimary
    )
    static let secondary = JRButtonKind(
        height: Size.button, radius: Radius.pt14, padding: Space.pt20, gap: Space.pt8, iconSize: Size.iconMD,
        text: .button, background: .surfaceSecondary, foreground: .ink
    )
    static let primaryLarge = JRButtonKind(
        height: Size.buttonLarge, radius: Radius.pt14, padding: Space.pt20, gap: Space.pt8, iconSize: Size.iconMD,
        text: .button, background: .primaryFill, foreground: .onPrimary
    )
    static let ctaLight = JRButtonKind(
        height: Size.buttonXL, radius: Radius.pt16, padding: Space.pt20, gap: Space.pt10, iconSize: Size.icon,
        text: .cta, background: .floating, foreground: .onFloating, iconTint: .accent
    )
    static let ctaOutline = JRButtonKind(
        height: Size.buttonXL, radius: Radius.pt16, padding: Space.pt20, gap: Space.pt10, iconSize: Size.icon,
        text: .cta, background: nil, foreground: .onColored, border: .chromeBorder
    )
    static let small = JRButtonKind(
        height: Size.buttonSmall, radius: Radius.pt12, padding: Space.pt14, gap: Space.pt8, iconSize: Size.iconSM,
        text: .chip, background: .floating, foreground: .onFloating, fillsWidth: false
    )
    static let chip = JRButtonKind(
        height: Size.hit, radius: Radius.pt14, padding: Space.pt14, gap: Space.pt6, iconSize: Size.iconMD,
        text: .chip, background: .floating, foreground: .onFloating, fillsWidth: false
    )
}

struct JRButton: View {
    let title: LocalizedStringKey
    var icon: ImageResource?
    var kind: JRButtonKind = .primary
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            JRButtonLabel(title: title, icon: icon, kind: kind)
        }
        .buttonStyle(JRButtonStyle(kind: kind))
    }
}

struct JRButtonLabel: View {
    let title: LocalizedStringKey
    let icon: ImageResource?
    let kind: JRButtonKind

    var body: some View {
        HStack(spacing: kind.gap) {
            if let icon {
                JRIcon(resource: icon, size: kind.iconSize)
                    .foregroundStyle(Color(kind.iconTint ?? kind.foreground))
            }
            Text(title)
                .lineLimit(2)
                .multilineTextAlignment(.center)
        }
    }
}

struct JRButtonStyle: ButtonStyle {
    let kind: JRButtonKind

    func makeBody(configuration: Configuration) -> some View {
        JRButtonChrome(kind: kind, isPressed: configuration.isPressed) {
            configuration.label
        }
    }
}

struct JRButtonChrome<Label: View>: View {
    let kind: JRButtonKind
    let isPressed: Bool
    @ViewBuilder let label: () -> Label
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        label()
            .jrTextStyle(kind.text)
            .foregroundStyle(Color(kind.foreground))
            .padding(.horizontal, kind.padding)
            .frame(maxWidth: kind.fillsWidth ? .infinity : nil)
            .frame(minHeight: kind.height)
            .background(background)
            .overlay(border)
            .contentShape(shape)
            .colorMultiply(Color(white: isPressed ? 0.88 : 1))
            .opacity(isEnabled ? 1 : 0.4)
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: kind.radius, style: .continuous)
    }

    @ViewBuilder private var background: some View {
        if let fill = kind.background {
            shape.fill(Color(fill))
        }
    }

    @ViewBuilder private var border: some View {
        if let stroke = kind.border {
            shape.strokeBorder(Color(stroke), lineWidth: 1)
        }
    }
}

#Preview("Button · Primary and secondary", traits: .sizeThatFitsLayout) {
    PreviewPair { ButtonPreview.sheetActions {} }
}

#Preview("Button · Primary with icon", traits: .sizeThatFitsLayout) {
    PreviewPair { JRButton(title: "Google マップで開く", icon: .pin, kind: .primaryLarge) {} }
}

#Preview("Button · States", traits: .sizeThatFitsLayout) {
    PreviewPair { ButtonPreview.states {} }
}

#Preview("Button · On dark", traits: .sizeThatFitsLayout) {
    PreviewPair(ground: .ink) { ButtonPreview.onDark {} }
}

#Preview("Button · Chip", traits: .sizeThatFitsLayout) {
    PreviewPair(ground: .map) { JRButton(title: "地図を開く", icon: .map, kind: .chip) {} }
}

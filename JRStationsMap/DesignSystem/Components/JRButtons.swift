import SwiftUI

enum JRButtonVariant: String, CaseIterable, Identifiable {
    case primary
    case secondary
    case inverse
    case outline
    case accent

    var id: String { rawValue }

    var background: JRColorToken {
        switch self {
        case .primary: JRPalette.ink
        case .secondary: JRPalette.surfaceMuted
        case .inverse: JRPalette.surface
        case .outline: JRPalette.clear
        case .accent: JRPalette.accentBlue
        }
    }

    var foreground: JRColorToken {
        switch self {
        case .primary, .accent: JRPalette.surface
        case .secondary, .inverse: JRPalette.ink
        case .outline: JRPalette.onDark
        }
    }

    var border: JRColorToken {
        self == .outline ? JRPalette.darkOutline : JRPalette.clear
    }
}

enum JRButtonSize: String, CaseIterable, Identifiable {
    case compact
    case regular
    case large

    var id: String { rawValue }

    var height: CGFloat {
        switch self {
        case .compact: JRSize.compactControl
        case .regular: JRSize.button
        case .large: JRSize.largeButton
        }
    }

    var cornerRadius: CGFloat {
        switch self {
        case .compact: JRRadius.radius12
        case .regular: JRRadius.radius14
        case .large: JRRadius.radius16
        }
    }

    var textStyle: JRTextStyle {
        switch self {
        case .compact: .chip
        case .regular: .bodyEmphasis
        case .large: .buttonLarge
        }
    }
}

struct JRButtonStyle: ButtonStyle {
    var variant = JRButtonVariant.primary
    var size = JRButtonSize.regular
    var isFullWidth = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .jrTextStyle(size.textStyle)
            .foregroundStyle(variant.foreground)
            .padding(.horizontal, JRSpacing.space14)
            .frame(maxWidth: isFullWidth ? .infinity : nil, minHeight: size.height)
            .background(variant.background, in: .rect(cornerRadius: size.cornerRadius))
            .overlay {
                RoundedRectangle(cornerRadius: size.cornerRadius)
                    .strokeBorder(variant.border, lineWidth: JRStroke.hairline)
            }
            .contentShape(.rect(cornerRadius: size.cornerRadius))
            .opacity(configuration.isPressed ? 0.85 : 1)
    }
}

struct JRButton: View {
    let title: String
    var icon: JRIcon?
    var variant = JRButtonVariant.primary
    var size = JRButtonSize.regular
    var isFullWidth = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: JRSpacing.space8) {
                if let icon {
                    JRIconView(icon: icon, size: JRIconSize.large)
                }
                Text(title)
            }
        }
        .buttonStyle(JRButtonStyle(variant: variant, size: size, isFullWidth: isFullWidth))
    }
}

enum JRIconButtonTone: String, CaseIterable, Identifiable {
    case light
    case dark
    case plain

    var id: String { rawValue }

    var background: JRColorToken {
        switch self {
        case .light: JRPalette.surface
        case .dark: JRPalette.darkControl
        case .plain: JRPalette.clear
        }
    }

    var foreground: JRColorToken {
        self == .dark ? JRPalette.surface : JRPalette.ink
    }
}

struct JRIconButton: View {
    let icon: JRIcon
    let label: String
    var tone = JRIconButtonTone.light
    var diameter = JRSize.control
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            JRIconView(icon: icon, size: JRIconSize.xLarge)
                .foregroundStyle(tone.foreground)
                .frame(width: diameter, height: diameter)
                .background(tone.background, in: .rect(cornerRadius: JRRadius.radius14))
                .contentShape(.rect(cornerRadius: JRRadius.radius14))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

struct JRSearchBarButton: View {
    var placeholder = "Search JR stations"
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: JRSpacing.space10) {
                JRIconView(icon: .search, size: JRIconSize.xLarge)
                    .foregroundStyle(JRPalette.ink)
                Text(placeholder)
                    .jrTextStyle(.bodyMedium)
                    .foregroundStyle(JRPalette.textMuted)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, JRSpacing.space16)
            .frame(height: JRSize.searchBar)
            .background(JRPalette.surface, in: .rect(cornerRadius: JRRadius.radius16))
            .contentShape(.rect(cornerRadius: JRRadius.radius16))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Search stations, lines or places")
    }
}

#Preview {
    VStack(spacing: 12) {
        JRButton(title: "Use my location", icon: .navigation, action: {})
        JRButton(title: "Browse the map instead", variant: .outline, action: {})
        JRIconButton(icon: .chevronLeft, label: "Back", tone: .dark, action: {})
        JRSearchBarButton(action: {})
    }
    .padding()
    .background(JRPalette.ink.color)
}

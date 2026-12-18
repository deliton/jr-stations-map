import SwiftUI

@MainActor
enum ButtonPreview {
    static func sheetActions(_ action: @escaping () -> Void) -> some View {
        HStack(spacing: Space.pt10) {
            JRButton(title: "Open station", kind: .primary, action: action)
            JRButton(title: "What's nearby", kind: .secondary, action: action)
        }
    }

    static func states(_ action: @escaping () -> Void) -> some View {
        VStack(spacing: Space.pt10) {
            JRButton(title: "Open station", action: action)
            JRButtonChrome(kind: .primary, isPressed: true) {
                JRButtonLabel(title: "Open station", icon: nil, kind: .primary)
            }
            JRButton(title: "Open station", action: action)
                .disabled(true)
        }
    }

    static func onDark(_ action: @escaping () -> Void) -> some View {
        VStack(spacing: Space.pt10) {
            JRButton(title: "Use my location", icon: .navigate, kind: .ctaLight, action: action)
            JRButton(title: "Browse the map instead", kind: .ctaOutline, action: action)
            JRButton(title: "See what's nearby", icon: .map, kind: .small, action: action)
        }
    }
}

@MainActor
enum IconButtonPreview {
    static func overMap(_ action: @escaping () -> Void) -> some View {
        HStack(spacing: Space.pt12) {
            JRIconButton(icon: .back, label: "Back", kind: .floating, action: action)
            JRIconButton(icon: .navigate, label: "Recenter", kind: .fab, action: action)
        }
    }

    static func onContent(_ action: @escaping () -> Void) -> some View {
        HStack(spacing: Space.pt12) {
            JRIconButton(icon: .map, label: "Show on map", kind: .square, action: action)
            JRIconButton(icon: .back, label: "Back", kind: .plain, action: action)
        }
    }
}

struct IconSetPreview: View {
    private let columns = Array(repeating: GridItem(.flexible(), spacing: Space.pt8), count: 6)

    var body: some View {
        LazyVGrid(columns: columns, spacing: Space.pt12) {
            ForEach(JRPalette.icons, id: \.token) { icon in
                VStack(spacing: Space.pt4) {
                    JRIcon(resource: icon.resource, size: Size.iconLG)
                        .foregroundStyle(Color(.ink))
                    Text(icon.token)
                        .jrTextStyle(.smallLabel)
                        .foregroundStyle(Color(.textSecondary))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
            }
        }
    }
}

enum ListGroupPreview {
    static let note = "Also at this station: Kintetsu Kyoto Line and the Karasuma subway line."
}

@MainActor
enum NavCardPreview {
    static func history(_ action: @escaping () -> Void) -> some View {
        NavCard(
            title: "History of the area", subtitle: "From Heian-kyō to the railway age",
            icon: .clockHistory, style: .dark, action: action
        )
    }

    static func nearby(_ action: @escaping () -> Void) -> some View {
        NavCard(
            title: "Things to do nearby", subtitle: "Temples, food, museums within walking distance",
            icon: .walker, style: .light, action: action
        )
    }
}

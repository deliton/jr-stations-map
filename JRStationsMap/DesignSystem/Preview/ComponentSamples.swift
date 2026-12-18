import SwiftUI

@MainActor
enum ButtonPreview {
    static var sheetActions: some View {
        HStack(spacing: Space.pt10) {
            JRButton(title: "Open station", kind: .primary) {}
            JRButton(title: "What's nearby", kind: .secondary) {}
        }
    }

    static var states: some View {
        VStack(spacing: Space.pt10) {
            JRButton(title: "Open station") {}
            JRButtonChrome(kind: .primary, isPressed: true) {
                JRButtonLabel(title: "Open station", icon: nil, kind: .primary)
            }
            JRButton(title: "Open station") {}
                .disabled(true)
        }
    }

    static var onDark: some View {
        VStack(spacing: Space.pt10) {
            JRButton(title: "Use my location", icon: .navigate, kind: .ctaLight) {}
            JRButton(title: "Browse the map instead", kind: .ctaOutline) {}
            JRButton(title: "See what's nearby", icon: .map, kind: .small) {}
        }
    }
}

@MainActor
enum IconButtonPreview {
    static var overMap: some View {
        HStack(spacing: Space.pt12) {
            JRIconButton(icon: .back, label: "Back", kind: .floating) {}
            JRIconButton(icon: .navigate, label: "Recenter", kind: .fab) {}
        }
    }

    static var onContent: some View {
        HStack(spacing: Space.pt12) {
            JRIconButton(icon: .map, label: "Show on map", kind: .square) {}
            JRIconButton(icon: .back, label: "Back", kind: .plain) {}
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
    static var history: some View {
        NavCard(
            title: "History of the area", subtitle: "From Heian-kyō to the railway age",
            icon: .clockHistory, style: .dark
        ) {}
    }

    static var nearby: some View {
        NavCard(
            title: "Things to do nearby", subtitle: "Temples, food, museums within walking distance",
            icon: .walker, style: .light
        ) {}
    }
}

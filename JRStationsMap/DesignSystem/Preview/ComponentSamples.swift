import SwiftUI

@MainActor
enum ButtonPreview {
    static func sheetActions(_ action: @escaping () -> Void) -> some View {
        HStack(spacing: Space.pt10) {
            JRButton(title: "駅の詳細", kind: .primary, action: action)
            JRButton(title: "周辺スポット", kind: .secondary, action: action)
        }
    }

    static func states(_ action: @escaping () -> Void) -> some View {
        VStack(spacing: Space.pt10) {
            JRButton(title: "駅の詳細", action: action)
            JRButtonChrome(kind: .primary, isPressed: true) {
                JRButtonLabel(title: "駅の詳細", icon: nil, kind: .primary)
            }
            JRButton(title: "駅の詳細", action: action)
                .disabled(true)
        }
    }

    static func onDark(_ action: @escaping () -> Void) -> some View {
        VStack(spacing: Space.pt10) {
            JRButton(title: "現在地を使う", icon: .navigate, kind: .ctaLight, action: action)
            JRButton(title: "地図から探す", kind: .ctaOutline, action: action)
            JRButton(title: "周辺スポットを見る", icon: .map, kind: .small, action: action)
        }
    }
}

@MainActor
enum IconButtonPreview {
    static func overMap(_ action: @escaping () -> Void) -> some View {
        HStack(spacing: Space.pt12) {
            JRIconButton(icon: .back, label: "戻る", kind: .floating, action: action)
            JRIconButton(icon: .navigate, label: "現在地に戻る", kind: .fab, action: action)
        }
    }

    static func onContent(_ action: @escaping () -> Void) -> some View {
        HStack(spacing: Space.pt12) {
            JRIconButton(icon: .map, label: "地図で見る", kind: .square, action: action)
            JRIconButton(icon: .back, label: "戻る", kind: .plain, action: action)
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
    static let note = LocalizedText(
        japanese: "この駅では近鉄京都線と地下鉄烏丸線にも乗り換えできます。",
        english: "Also at this station: Kintetsu Kyoto Line and the Karasuma subway line."
    )
}

@MainActor
enum NavCardPreview {
    static func history(_ action: @escaping () -> Void) -> some View {
        NavCard(
            title: "この地域の歴史", subtitle: "平安京から鉄道の時代まで",
            icon: .clockHistory, style: .dark, action: action
        )
    }

    static func nearby(_ action: @escaping () -> Void) -> some View {
        NavCard(
            title: "周辺の見どころ", subtitle: "徒歩圏内の寺院・グルメ・博物館",
            icon: .walker, style: .light, action: action
        )
    }
}

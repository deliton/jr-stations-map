import SwiftUI

struct MapsLink: Hashable {
    let defaultApp: URL?
    let appleMaps: URL?

    init(_ coordinate: Coordinate, name: String) {
        let point = "\(coordinate.latitude),\(coordinate.longitude)"
        var handoff = URLComponents()
        handoff.scheme = "geo-navigation"
        handoff.host = ""
        handoff.path = "/place"
        handoff.queryItems = [URLQueryItem(name: "coordinate", value: point)]
        defaultApp = handoff.url
        var apple = URLComponents()
        apple.scheme = "https"
        apple.host = "maps.apple.com"
        apple.path = "/"
        apple.queryItems = [URLQueryItem(name: "ll", value: point), URLQueryItem(name: "q", value: name)]
        appleMaps = apple.url
    }

    @MainActor
    func open(with openURL: OpenURLAction) {
        guard let defaultApp else { return }
        openURL(defaultApp) { accepted in
            if !accepted, let appleMaps {
                openURL(appleMaps)
            }
        }
    }
}

struct OpenMapButton: View {
    let station: StationSummary
    var kind = JRButtonKind.chip
    @Environment(\.openURL) private var openURL
    @Environment(\.locale) private var locale

    var body: some View {
        JRButton(title: "地図を開く", icon: .map, kind: kind, action: open)
            .accessibilityHint(Text("ふだんの地図アプリで駅を開きます"))
            .accessibilityIdentifier("station.openMap")
    }

    func open() {
        MapsLink(station.coordinate, name: station.name.resolved(for: locale)).open(with: openURL)
    }
}

extension JRButtonKind {
    static let chipOnDark = JRButtonKind(
        height: Size.hit, radius: Radius.pt14, padding: Space.pt14, gap: Space.pt6, iconSize: Size.iconMD,
        text: .chip, background: .chromeButton, foreground: .onDark, fillsWidth: false
    )
}

#Preview("Station · Open map", traits: .sizeThatFitsLayout) {
    PreviewPair(ground: .ink) {
        HStack(spacing: Space.pt16) {
            OpenMapButton(station: StationSample.kyotoSummary)
            OpenMapButton(station: StationSample.kyotoSummary, kind: .chipOnDark)
        }
    }
}

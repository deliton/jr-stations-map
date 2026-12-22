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
    func opening(with openURL: OpenURLAction) -> () -> Void {
        let choices = ArraySlice([defaultApp, appleMaps].compactMap { $0 })
        return { Self.open(choices, with: openURL) }
    }

    @MainActor
    private static func open(_ choices: ArraySlice<URL>, with openURL: OpenURLAction) {
        guard let next = choices.first else { return }
        openURL(next) { accepted in
            if !accepted {
                open(choices.dropFirst(), with: openURL)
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
        let link = MapsLink(station.coordinate, name: station.name.resolved(for: locale))
        JRButton(title: "地図を開く", icon: .map, kind: kind, action: link.opening(with: openURL))
            .accessibilityHint(Text("ふだんの地図アプリで駅を開きます"))
            .accessibilityIdentifier("station.openMap")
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

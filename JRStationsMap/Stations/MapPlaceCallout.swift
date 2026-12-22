import SwiftUI

struct CalloutSpot: Equatable {
    static let margin: CGFloat = Space.pt12
    static let tailInset: CGFloat = 24
    static let roomAbove: CGFloat = 150
    static let gap: CGFloat = Space.pt4

    let edge: CGPoint
    let tailOffset: CGFloat
    let placement: CalloutPlacement

    init?(tip: CGPoint, in size: CGSize) {
        guard CGRect(origin: .zero, size: size).contains(tip) else { return nil }
        let half = MapCallout.width / 2
        let furthest = max(half + Self.margin, size.width - half - Self.margin)
        let middle = min(max(tip.x, half + Self.margin), furthest)
        let reach = half - Self.tailInset
        placement = tip.y > Self.roomAbove ? .abovePin : .belowPin
        let height = placement == .abovePin ? tip.y - MapPinLayout.pinBox.height - Self.gap : tip.y + Self.gap
        edge = CGPoint(x: middle, y: height)
        tailOffset = min(max(tip.x - middle, -reach), reach)
    }
}

struct MapCalloutLayer: View {
    let places: MapPlacesModel
    let onOpen: (String) -> Void
    @AccessibilityFocusState private var isFocused: Bool

    var body: some View {
        if let place = places.selected, let tip = places.calloutTip {
            GeometryReader { geometry in
                let origin = geometry.frame(in: .global).origin
                let local = CGPoint(x: tip.x - origin.x, y: tip.y - origin.y)
                if let spot = CalloutSpot(tip: local, in: geometry.size) {
                    MapPlaceCallout(place: place, spot: spot, onOpen: onOpen)
                        .accessibilityFocused($isFocused)
                }
            }
            .onChange(of: place.id, initial: true) { isFocused = true }
        }
    }
}

struct MapPlaceCallout: View {
    let place: MapPlaceRecord
    let spot: CalloutSpot
    let onOpen: (String) -> Void

    var body: some View {
        Color.clear
            .frame(width: MapCallout.width, height: 0)
            .overlay(alignment: spot.placement == .abovePin ? .bottom : .top) { callout }
            .position(spot.edge)
    }

    func open() {
        onOpen(place.id)
    }

    private var callout: some View {
        MapCallout(
            place: MapPlace(place),
            category: place.kind.category,
            walkMinutes: place.walkMinutes,
            placement: spot.placement,
            tailOffset: spot.tailOffset,
            action: open
        )
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityIdentifier("map.callout")
    }
}

enum MapPlaceSample {
    static let toji = place("Q1046403", "temple", LocalizedText(japanese: "東寺", english: "Tō-ji"), landmark: true)
    static let nijo = place(
        "Q1013399", "castle", LocalizedText(japanese: "元離宮二条城", english: "Nijō Castle"), landmark: true
    )
    static let tower = place("Q1201304", "view", LocalizedText(japanese: "京都タワー", english: "Kyoto Tower"))
    static let all = [
        toji,
        nijo,
        place("Q714828", "shrine", LocalizedText(japanese: "伏見稲荷大社", english: "Fushimi Inari")),
        place("Q795048", "garden", LocalizedText(japanese: "渉成園", english: "Shōsei Garden")),
        place("Q147286", "museum", LocalizedText(japanese: "京都国立博物館", english: "Kyoto National Museum")),
        place("osm:node/1", "food", LocalizedText(japanese: "京都拉麺小路", english: "Kyoto Ramen Kōji")),
        tower,
    ]

    static func place(
        _ id: String, _ category: String, _ name: LocalizedText, landmark: Bool = false
    ) -> MapPlaceRecord {
        MapPlaceRecord(
            id: id, category: category, name: name, coordinate: Coordinate(latitude: 34.98, longitude: 135.75),
            isLandmark: landmark, walkMinutes: 15
        )
    }
}

struct CalloutPreviewRow: View {
    static let size = CGSize(width: 375, height: 200)

    let tip: CGPoint
    let onOpen: (String) -> Void

    var body: some View {
        ZStack(alignment: .topLeading) {
            MapPlaceButton(place: MapPlaceSample.toji, isSelected: true, onSelect: onOpen)
                .offset(x: tip.x - MapPinLayout.pinBox.width / 2, y: tip.y - MapPinLayout.pinBox.height)
            if let spot = CalloutSpot(tip: tip, in: Self.size) {
                MapPlaceCallout(place: MapPlaceSample.toji, spot: spot, onOpen: onOpen)
            }
        }
        .frame(width: Self.size.width, height: Self.size.height)
    }
}

#Preview("Map · Place callout at the edges", traits: .sizeThatFitsLayout) {
    PreviewPair(ground: .map, inset: 0) {
        VStack(spacing: 0) {
            CalloutPreviewRow(tip: CGPoint(x: 34, y: 180)) { _ in }
            CalloutPreviewRow(tip: CGPoint(x: 340, y: 180)) { _ in }
            CalloutPreviewRow(tip: CGPoint(x: 187, y: 60)) { _ in }
            CalloutPreviewRow(tip: CGPoint(x: 34, y: 60)) { _ in }
        }
    }
}

import SwiftUI

struct PinTail: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

enum PinLayer {
    case history
    case sights

    var tint: ColorResource {
        switch self {
        case .history: .history
        case .sights: .sights
        }
    }

    var onTint: ColorResource {
        switch self {
        case .history: .onColored
        case .sights: .onSights
        }
    }
}

struct MapPinSize {
    let diameter: CGFloat
    let icon: CGFloat

    static let tail = CGSize(width: 12, height: 8)
    static let overlap: CGFloat = 1

    var height: CGFloat { diameter + Self.tail.height - Self.overlap }

    static let large = MapPinSize(diameter: Size.pinLarge, icon: Size.icon)
    static let small = MapPinSize(diameter: Size.pin, icon: Size.iconSM)
}

struct MapPlace: Identifiable {
    let id: String
    let name: LocalizedText
    let icon: ImageResource
    let layer: PinLayer

    init(id: String? = nil, name: LocalizedText, icon: ImageResource, layer: PinLayer) {
        self.id = id ?? name.japanese
        self.name = name
        self.icon = icon
        self.layer = layer
    }

    static let toji = MapPlace(name: LocalizedText(japanese: "東寺", english: "Tō-ji"), icon: .pagoda, layer: .history)
    static let honganji = MapPlace(
        name: LocalizedText(japanese: "東本願寺", english: "Higashi Hongan-ji"), icon: .temple, layer: .history
    )
    static let kyotoTower = MapPlace(
        name: LocalizedText(japanese: "京都タワー", english: "Kyoto Tower"), icon: .tower, layer: .sights
    )
    static let railwayMuseum = MapPlace(
        name: LocalizedText(japanese: "京都鉄道博物館", english: "Kyoto Railway Museum"), icon: .train, layer: .sights
    )
    static let fushimiInari = MapPlace(
        name: LocalizedText(japanese: "伏見稲荷大社", english: "Fushimi Inari"), icon: .toriiAlt, layer: .sights
    )

    static let aroundKyoto: [MapPlace] = [.toji, .honganji, .kyotoTower, .railwayMuseum, .fushimiInari]
}

struct MapPin: View {
    static let shadowReach: CGFloat = 20

    let place: MapPlace
    let size: MapPinSize
    @Environment(\.locale) private var locale

    var body: some View {
        Canvas { context, area in
            if let pin = context.resolveSymbol(id: place.id) {
                context.draw(pin, in: CGRect(origin: .zero, size: area))
            }
        } symbols: {
            MapPinDrawing(place: place, size: size, shadow: .pinOnCanvas)
                .padding(Self.shadowReach)
                .tag(place.id)
        }
        .frame(width: size.diameter + 2 * Self.shadowReach, height: size.height + 2 * Self.shadowReach)
        .padding(-Self.shadowReach)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(place.name.resolved(for: locale))
    }
}

struct MapPinDrawing: View {
    let place: MapPlace
    let size: MapPinSize
    let shadow: JRShadow

    var body: some View {
        VStack(spacing: -MapPinSize.overlap) {
            JRIcon(resource: place.icon, size: size.icon)
                .foregroundStyle(Color(place.layer.onTint))
                .frame(width: size.diameter, height: size.diameter)
                .background(Color(place.layer.tint), in: Circle())
                .overlay(Circle().strokeBorder(Color(.onColored), lineWidth: 2.5))
            PinTail()
                .fill(Color(.onColored))
                .frame(width: MapPinSize.tail.width, height: MapPinSize.tail.height)
        }
        .jrShadow(shadow)
    }
}

struct MapPinRow: View {
    let size: MapPinSize

    var body: some View {
        HStack(spacing: Space.pt14) {
            ForEach(MapPlace.aroundKyoto) { MapPin(place: $0, size: size) }
        }
    }
}

#Preview("MapPin · Large", traits: .sizeThatFitsLayout) {
    PreviewPair(ground: .map) { MapPinRow(size: .large) }
}

#Preview("MapPin · Small", traits: .sizeThatFitsLayout) {
    PreviewPair(ground: .map) { MapPinRow(size: .small) }
}

import SwiftUI

struct PhotoPlaceholder: View {
    var body: some View {
        LinearGradient(
            stops: [
                Gradient.Stop(color: Color(.photoPlaceholderStart), location: 0),
                Gradient.Stop(color: Color(.photoPlaceholderMid), location: 0.55),
                Gradient.Stop(color: Color(.photoPlaceholderEnd), location: 1),
            ],
            startPoint: UnitPoint(x: 0.32, y: 0),
            endPoint: UnitPoint(x: 0.68, y: 1)
        )
        .accessibilityHidden(true)
    }
}

struct EmptyPhoto: View {
    let icon: ImageResource
    let size: CGFloat

    var body: some View {
        PhotoPlaceholder()
            .overlay {
                JRIcon(resource: icon, size: size)
                    .foregroundStyle(Color(.onDarkSecondary))
            }
    }
}

enum PlaceCategory: CaseIterable {
    case temple
    case shrine
    case castle
    case garden
    case view
    case food
    case museum
    case park
    case nature
    case onsen
    case leisure
    case roadside
    case historic

    static let outings: [PlaceCategory] = [.park, .nature, .onsen, .leisure, .roadside, .historic]

    var title: LocalizedStringKey {
        switch self {
        case .temple: "寺院"
        case .shrine: "神社"
        case .castle: "城"
        case .garden: "庭園"
        case .view: "展望"
        case .food: "グルメ"
        case .museum: "博物館"
        default: outingTitle
        }
    }

    private var outingTitle: LocalizedStringKey {
        switch self {
        case .park: "公園"
        case .nature: "自然"
        case .onsen: "温泉"
        case .leisure: "レジャー"
        case .roadside: "道の駅"
        default: "史跡"
        }
    }

    var icon: ImageResource {
        switch self {
        case .temple: .temple
        case .shrine: .toriiAlt
        case .castle, .garden: .pagoda
        case .view: .tower
        case .food: .ramen
        case .museum: .museum
        default: outingIcon
        }
    }

    private var outingIcon: ImageResource {
        switch self {
        case .onsen: .onsen
        case .leisure: .ferrisWheel
        case .roadside: .signpost
        case .historic: .pagoda
        default: .tree
        }
    }

    var tint: ColorResource {
        switch self {
        case .temple, .shrine, .castle, .garden, .historic: .history
        case .food, .roadside: .categoryFood
        case .museum: .categoryMuseum
        default: .sights
        }
    }
}

struct Place: Identifiable, Hashable {
    let id: String
    let name: LocalizedText
    let category: PlaceCategory
    let distances: [TravelDistance]
    var note: LocalizedText?
    var photo: Photo?

    var icon: ImageResource {
        if distances.contains(where: \.isFerry) { return .ferry }
        return distances.contains(where: \.isRide) ? .train : .walker
    }

    static let nearKyoto: [Place] = [
        Place(
            id: "Q1201304",
            name: LocalizedText(japanese: "京都タワー", english: "Kyoto Tower"),
            category: .view, distances: [.walk(minutes: 1)]
        ),
        Place(
            id: "ramen-koji",
            name: LocalizedText(japanese: "京都拉麺小路", english: "Kyoto Ramen Kōji"),
            category: .food, distances: [.inStation]
        ),
        Place(
            id: "Q910281",
            name: LocalizedText(japanese: "東本願寺", english: "Higashi Hongan-ji"),
            category: .temple, distances: [.walk(minutes: 7)]
        ),
        Place(
            id: "Q24014029",
            name: LocalizedText(japanese: "京都鉄道博物館", english: "Kyoto Railway Museum"),
            category: .museum, distances: [.stops(1)]
        ),
    ]
}

struct CategoryTag: View {
    let category: PlaceCategory

    var body: some View {
        HStack(spacing: Space.pt6) {
            Circle()
                .fill(Color(category.tint))
                .frame(width: 7, height: 7)
            Text(category.title)
                .jrTextStyle(.smallLabel)
        }
        .foregroundStyle(Color(.onDark))
        .padding(.horizontal, Space.pt9)
        .frame(height: 24)
        .background(Color(.chromeScrim), in: Capsule())
    }
}

struct PlaceCard: View {
    let place: Place
    let onSelect: (Place) -> Void
    @Environment(\.locale) private var locale

    var body: some View {
        Button(action: select) {
            VStack(alignment: .leading, spacing: 0) {
                Color.clear
                    .aspectRatio(1, contentMode: .fit)
                    .overlay { picture }
                    .clipped()
                    .overlay(alignment: .topLeading) {
                        CategoryTag(category: place.category)
                            .padding(Space.pt8)
                    }
                details
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(Color(.surface))
            .clipShape(shape)
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("placeCard.\(place.id)")
    }

    @ViewBuilder private var picture: some View {
        if let photo = place.photo {
            CachedPhoto(photo: photo)
        } else {
            EmptyPhoto(icon: place.category.icon, size: Size.hub)
        }
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Radius.pt18, style: .continuous)
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: Space.pt2) {
            Text(place.name.resolved(for: locale))
                .jrTextStyle(.cardTitle)
                .foregroundStyle(Color(.ink))
                .multilineTextAlignment(.leading)
                .lineLimit(2)
            if place.name.counterpart(for: locale) != place.name.resolved(for: locale) {
                Text(place.name.counterpart(for: locale))
                    .jrTextStyle(.jpCaption)
                    .foregroundStyle(Color(.textSecondary))
            }
            HStack(spacing: Space.pt5) {
                JRIcon(resource: place.icon, size: Size.iconXS)
                TravelDistance.joined(place.distances)
                    .jrTextStyle(.label)
            }
            .foregroundStyle(Color(.textLabel))
            .padding(.top, Space.pt6)
            if let note = place.note {
                Text(note.resolved(for: locale))
                    .jrTextStyle(.meta)
                    .foregroundStyle(Color(.textSecondary))
                    .multilineTextAlignment(.leading)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Space.pt12)
        .padding(.top, Space.pt10)
        .padding(.bottom, Space.pt12)
    }

    func select() {
        onSelect(place)
    }
}

struct PlaceGrid: View {
    let places: [Place]
    let onSelect: (Place) -> Void

    var body: some View {
        Grid(horizontalSpacing: Space.pt12, verticalSpacing: Space.pt12) {
            ForEach(Self.rows(of: places), id: \.self) { row in
                GridRow {
                    ForEach(row) { PlaceCard(place: $0, onSelect: onSelect) }
                    if row.count == 1 {
                        Color.clear
                            .frame(maxWidth: .infinity)
                            .gridCellUnsizedAxes(.vertical)
                            .accessibilityHidden(true)
                    }
                }
            }
        }
    }

    static func rows(of places: [Place]) -> [[Place]] {
        stride(from: 0, to: places.count, by: 2).map { Array(places[$0..<min($0 + 2, places.count)]) }
    }
}

#Preview("PlaceCard · Grid", traits: .sizeThatFitsLayout) {
    PreviewPair { PlaceGrid(places: Place.nearKyoto) { _ in } }
}

#Preview("PlaceCard · Single", traits: .sizeThatFitsLayout) {
    PreviewPair { PlaceGrid(places: [Place.nearKyoto[0]]) { _ in } }
}

#Preview("PlaceCard · Outing tags", traits: .sizeThatFitsLayout) {
    PreviewPair(ground: .map) {
        VStack(alignment: .leading, spacing: Space.pt8) {
            HStack(spacing: Space.pt8) {
                ForEach(PlaceCategory.outings.prefix(3), id: \.self) { CategoryTag(category: $0) }
            }
            HStack(spacing: Space.pt8) {
                ForEach(PlaceCategory.outings.suffix(3), id: \.self) { CategoryTag(category: $0) }
            }
        }
    }
}

#Preview("PlaceCard · Tags", traits: .sizeThatFitsLayout) {
    PreviewPair(ground: .map) {
        HStack(spacing: Space.pt8) {
            CategoryTag(category: .temple)
            CategoryTag(category: .view)
            CategoryTag(category: .food)
            CategoryTag(category: .museum)
        }
    }
}

#Preview("EmptyPhoto · Categories", traits: .sizeThatFitsLayout) {
    PreviewPair {
        LazyVGrid(columns: Array(repeating: GridItem(.fixed(90), spacing: Space.pt8), count: 3), spacing: Space.pt8) {
            ForEach(PlaceCategory.allCases, id: \.self) { category in
                EmptyPhoto(icon: category.icon, size: Size.hub)
                    .frame(width: 90, height: 90)
                    .clipShape(RoundedRectangle(cornerRadius: Radius.pt12, style: .continuous))
            }
        }
    }
}

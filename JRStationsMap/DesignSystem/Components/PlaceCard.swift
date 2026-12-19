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

enum PlaceCategory {
    case temple
    case view
    case food
    case museum

    var title: String {
        switch self {
        case .temple: "Temple"
        case .view: "View"
        case .food: "Food"
        case .museum: "Museum"
        }
    }

    var tint: ColorResource {
        switch self {
        case .temple: .history
        case .view: .sights
        case .food: .categoryFood
        case .museum: .categoryMuseum
        }
    }
}

struct Place: Identifiable, Hashable {
    let name: String
    let kanji: String
    let category: PlaceCategory
    let distance: String

    var id: String { name }

    static let nearKyoto: [Place] = [
        Place(name: "Kyoto Tower", kanji: "京都タワー", category: .view, distance: "1 min"),
        Place(name: "Kyoto Ramen Kōji", kanji: "京都拉麺小路", category: .food, distance: "In station"),
        Place(name: "Higashi Hongan-ji", kanji: "東本願寺", category: .temple, distance: "7 min"),
        Place(name: "Kyoto Railway Museum", kanji: "京都鉄道博物館", category: .museum, distance: "1 stop"),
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

    var body: some View {
        Button(action: select) {
            VStack(alignment: .leading, spacing: 0) {
                PhotoPlaceholder()
                    .aspectRatio(1, contentMode: .fit)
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
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Radius.pt18, style: .continuous)
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: Space.pt2) {
            Text(place.name)
                .jrTextStyle(.cardTitle)
                .foregroundStyle(Color(.ink))
                .multilineTextAlignment(.leading)
                .lineLimit(2)
            Text(place.kanji)
                .jrTextStyle(.jpCaption)
                .foregroundStyle(Color(.textSecondary))
            HStack(spacing: Space.pt5) {
                JRIcon(resource: .walker, size: Size.iconXS)
                Text(place.distance)
                    .jrTextStyle(.label)
            }
            .foregroundStyle(Color(.textLabel))
            .padding(.top, Space.pt6)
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

import Foundation

struct MapPlaceRecord: Identifiable, Hashable, Sendable {
    let id: String
    let category: String
    let name: LocalizedText
    let coordinate: Coordinate
    let isLandmark: Bool
    let walkMinutes: Int?

    var kind: PlaceKind { PlaceKind(category) }
}

import Foundation

extension PlaceDetail {
    static let openStreetMapSource = "openstreetmap"

    var credits: ScreenCredits {
        ScreenCredits(photos: photos, sources: sources, openStreetMap: dataSource == Self.openStreetMapSource)
    }
}

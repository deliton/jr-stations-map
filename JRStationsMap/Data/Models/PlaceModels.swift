import Foundation

struct PlaceSummary: Identifiable, Hashable, Sendable {
    let id: String
    let category: String
    let name: LocalizedText
    let coordinate: Coordinate
    let meters: Int
    let walkMinutes: Int
    let stops: Int?
    var via: LocalizedText?
    var photo: Photo?
}

struct PlaceStation: Identifiable, Hashable, Sendable {
    let station: StationSummary
    let walkMinutes: Int

    var id: String { station.id }
}

struct PlaceDetail: Identifiable, Hashable, Sendable {
    let id: String
    let category: String
    let name: LocalizedText
    let formalName: String?
    let city: LocalizedText?
    let coordinate: Coordinate
    let founded: String?
    let heightMeters: Double?
    let heritage: String?
    let summary: LocalizedText?
    let history: LocalizedText?
    let notes: LocalizedText?
    let website: URL?
    let photos: [Photo]
    let stations: [PlaceStation]

    func with(photos: [Photo], stations: [PlaceStation]) -> PlaceDetail {
        PlaceDetail(
            id: id, category: category, name: name, formalName: formalName, city: city, coordinate: coordinate,
            founded: founded, heightMeters: heightMeters, heritage: heritage, summary: summary, history: history,
            notes: notes, website: website, photos: photos, stations: stations
        )
    }
}

extension PlaceDetail {
    static func website(_ text: String) -> URL? {
        guard let url = URL(string: text), let scheme = url.scheme?.lowercased() else { return nil }
        return ["http", "https"].contains(scheme) && url.host != nil ? url : nil
    }
}

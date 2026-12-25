import Foundation

struct SearchResults: Hashable, Sendable {
    let query: String
    let stations: [StationSummary]
    let lines: [LineSummary]
    let places: [PlaceSearchHit]
    var stationLines: [String: [LineSummary]] = [:]

    var isEmpty: Bool {
        stations.isEmpty && lines.isEmpty && places.isEmpty
    }

    static func none(_ query: String) -> SearchResults {
        SearchResults(query: query, stations: [], lines: [], places: [])
    }
}

struct PlaceSearchHit: Identifiable, Hashable, Sendable {
    let id: String
    let category: String
    let name: LocalizedText
    let city: LocalizedText?
    var coordinate: Coordinate?
}

struct DatasetInfo: Hashable, Sendable {
    let schemaVersion: Int
    let fetchedOn: String?
    let stationCount: Int
    let placeCount: Int

    var hasPlaces: Bool {
        placeCount > 0
    }
}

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
    let attribution: String?
    let stationCount: Int
    let placeCount: Int

    var hasPlaces: Bool {
        placeCount > 0
    }

    var credits: [DataCredit] {
        (attribution ?? "").components(separatedBy: ". ").compactMap(DataCredit.init(sentence:))
    }
}

struct DataCredit: Hashable, Sendable {
    let subject: String
    let source: String

    init?(sentence: String) {
        let text = sentence.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines.union(["."]))
        guard !text.isEmpty else { return nil }
        let parts = text.components(separatedBy: ": ")
        subject = parts.count > 1 ? parts[0] : ""
        source = parts.dropFirst(parts.count > 1 ? 1 : 0).joined(separator: ": ")
    }
}

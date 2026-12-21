import Foundation

struct PlaceStationItem: Identifiable, Hashable, Sendable {
    let link: PlaceStation
    let lines: [LineSummary]

    var id: String { link.id }
}

struct PlaceContent: Hashable, Sendable {
    let place: PlaceDetail
    let stations: [PlaceStationItem]

    static func load(id: String, from store: (any StationStore)?) async throws -> PlaceContent? {
        guard let store, let place = try await store.place(id: id) else { return nil }
        var stations: [PlaceStationItem] = []
        for link in place.stations {
            let lines = try await store.station(id: link.station.id)?.lines.map(\.line) ?? []
            stations.append(PlaceStationItem(link: link, lines: lines))
        }
        return PlaceContent(place: place, stations: stations)
    }
}

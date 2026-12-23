import SwiftUI

struct StationStoreKey: EnvironmentKey {
    static let defaultValue: (any StationStore)? = nil
}

struct PhotoStoreKey: EnvironmentKey {
    static let defaultValue: PhotoStore? = nil
}

extension EnvironmentValues {
    var stationStore: (any StationStore)? {
        get { self[StationStoreKey.self] }
        set { self[StationStoreKey.self] = newValue }
    }

    var photoStore: PhotoStore? {
        get { self[PhotoStoreKey.self] }
        set { self[PhotoStoreKey.self] = newValue }
    }
}

struct MissingStore: StationStore {
    func dataset() async throws -> DatasetInfo { throw StationDatabaseError.open("missing") }
    func station(id: String) async throws -> StationDetail? { nil }
    func history(stationID: String) async throws -> StationHistory {
        StationHistory(events: [], glossary: [], sources: [], town: nil)
    }
    func places(near stationID: String) async throws -> [PlaceSummary] { [] }
    func place(id: String) async throws -> PlaceDetail? { nil }
    func mapPlaces(_ layer: PinLayer, in area: StationArea, limit: Int) async throws -> [MapPlaceRecord] { [] }
    func line(id: String) async throws -> LineProfile? { nil }
    func search(_ query: String) async throws -> SearchResults { .none(query) }
    func nearestStations(to coordinate: Coordinate, limit: Int) async throws -> [NearbyStation] { [] }
}

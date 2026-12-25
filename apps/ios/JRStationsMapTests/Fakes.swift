import Foundation

@testable import JRStationsMap

struct FailingStore: StationStore {
    func dataset() async throws -> DatasetInfo { throw StationDatabaseError.query("broken") }
    func station(id: String) async throws -> StationDetail? { throw StationDatabaseError.query("broken") }
    func history(stationID: String) async throws -> StationHistory { throw StationDatabaseError.query("broken") }
    func places(near stationID: String) async throws -> [PlaceSummary] { throw StationDatabaseError.query("broken") }
    func place(id: String) async throws -> PlaceDetail? { throw StationDatabaseError.query("broken") }
    func mapPlaces(_ layer: PinLayer, in area: StationArea, limit: Int) async throws -> [MapPlaceRecord] {
        throw StationDatabaseError.query("broken")
    }
    func line(id: String) async throws -> LineProfile? { throw StationDatabaseError.query("broken") }
    func search(_ query: String) async throws -> SearchResults { throw StationDatabaseError.query("broken") }
    func nearestStations(to coordinate: Coordinate, limit: Int) async throws -> [NearbyStation] {
        throw StationDatabaseError.query("broken")
    }
}

enum Fresh {
    static func defaults() -> UserDefaults {
        let name = "test.\(UUID().uuidString)"
        return UserDefaults(suiteName: name) ?? .standard
    }

    static func photos() -> PhotoStore {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        return PhotoStore(directory: directory) { _ in Data() }
    }
}

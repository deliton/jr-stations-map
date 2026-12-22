import Foundation

protocol StationStore: Sendable {
    func dataset() async throws -> DatasetInfo
    func station(id: String) async throws -> StationDetail?
    func history(stationID: String) async throws -> StationHistory
    func places(near stationID: String) async throws -> [PlaceSummary]
    func place(id: String) async throws -> PlaceDetail?
    func mapPlaces(_ layer: PinLayer, in area: StationArea, limit: Int) async throws -> [MapPlaceRecord]
    func line(id: String) async throws -> LineProfile?
    func search(_ query: String) async throws -> SearchResults
    func nearestStations(to coordinate: Coordinate, limit: Int) async throws -> [NearbyStation]
}

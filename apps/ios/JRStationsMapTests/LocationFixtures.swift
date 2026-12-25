import CoreLocation

@testable import JRStationsMap

enum LocationFixtures {
    static let yurakucho = UserFix(coordinate: Coordinate(latitude: 35.6745, longitude: 139.7628), accuracyMeters: 10)
    static let nara = UserFix(coordinate: Coordinate(latitude: 34.6803, longitude: 135.8190), accuracyMeters: 10)
    static let approximate = UserFix(
        coordinate: Coordinate(latitude: 34.6803, longitude: 135.8190), accuracyMeters: 3000)
    static let naha = UserFix(coordinate: Coordinate(latitude: 26.2124, longitude: 127.6792), accuracyMeters: 10)
    static let busan = UserFix(coordinate: Coordinate(latitude: 35.18, longitude: 129.08), accuracyMeters: 10)
    static let saoPaulo = UserFix(coordinate: Coordinate(latitude: -23.55, longitude: -46.63), accuracyMeters: 10)
}

@MainActor
final class FakeLocationSource: LocationSource {
    var access: LocationAccess
    var onEvent: ((LocationEvent) -> Void)?
    private(set) var asks = 0
    private(set) var starts = 0
    private(set) var stops = 0

    init(_ access: LocationAccess = .undecided) {
        self.access = access
    }

    func ask() {
        asks += 1
    }

    func start() {
        starts += 1
    }

    func stop() {
        stops += 1
    }
}

final class SilentLocationManager: CLLocationManager {
    var status = CLAuthorizationStatus.notDetermined
    private(set) var calls: [String] = []

    override var authorizationStatus: CLAuthorizationStatus {
        status
    }

    override func requestWhenInUseAuthorization() {
        calls.append("ask")
    }

    override func startUpdatingLocation() {
        calls.append("start")
    }

    override func stopUpdatingLocation() {
        calls.append("stop")
    }
}

import CoreLocation

enum LocationAccess: Equatable, Sendable {
    case undecided
    case denied
    case allowed

    init(_ status: CLAuthorizationStatus) {
        switch status {
        case .notDetermined: self = .undecided
        case .authorizedAlways, .authorizedWhenInUse: self = .allowed
        default: self = .denied
        }
    }
}

enum LocationEvent: Equatable, Sendable {
    case access(LocationAccess)
    case fix(UserFix)
    case failure
}

@MainActor
protocol LocationSource: AnyObject {
    var access: LocationAccess { get }
    var onEvent: ((LocationEvent) -> Void)? { get set }
    func ask()
    func start()
    func stop()
}

@MainActor
final class CoreLocationSource: NSObject, LocationSource {
    private let manager: CLLocationManager
    var onEvent: ((LocationEvent) -> Void)?

    init(manager: CLLocationManager = CLLocationManager()) {
        self.manager = manager
        super.init()
        manager.desiredAccuracy = kCLLocationAccuracyNearestTenMeters
        manager.delegate = self
    }

    var access: LocationAccess {
        LocationAccess(manager.authorizationStatus)
    }

    func ask() {
        manager.requestWhenInUseAuthorization()
    }

    func start() {
        manager.startUpdatingLocation()
    }

    func stop() {
        manager.stopUpdatingLocation()
    }

    nonisolated func send(_ event: LocationEvent) {
        MainActor.assumeIsolated { onEvent?(event) }
    }
}

extension CoreLocationSource: CLLocationManagerDelegate {
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        send(.access(LocationAccess(manager.authorizationStatus)))
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let fix = locations.last.flatMap({ UserFix($0) }) else { return }
        send(.fix(fix))
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: any Error) {
        guard (error as? CLError)?.code != .locationUnknown else { return }
        send(.failure)
    }
}

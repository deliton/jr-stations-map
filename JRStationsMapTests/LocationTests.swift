import CoreLocation
import SwiftUI
import Testing

@testable import JRStationsMap

@MainActor
@Suite(.serialized)
struct LocationTests {
    @Test(arguments: [
        (CLAuthorizationStatus.notDetermined, LocationAccess.undecided),
        (.restricted, .denied),
        (.denied, .denied),
        (.authorizedAlways, .allowed),
        (.authorizedWhenInUse, .allowed),
    ])
    func everySystemAnswerHasAnAccess(status: CLAuthorizationStatus, access: LocationAccess) {
        #expect(LocationAccess(status) == access)
    }

    @Test func theSystemSourceForwardsWhatCoreLocationSays() {
        let manager = SilentLocationManager()
        let source = CoreLocationSource(manager: manager)
        var events: [LocationEvent] = []
        source.onEvent = { events.append($0) }
        #expect(source.access == .undecided)
        source.ask()
        source.start()
        source.stop()
        #expect(manager.calls == ["ask", "start", "stop"])
        manager.status = .authorizedWhenInUse
        source.locationManagerDidChangeAuthorization(manager)
        source.locationManager(manager, didUpdateLocations: [])
        source.locationManager(manager, didUpdateLocations: [Self.location(accuracy: 12)])
        source.locationManager(manager, didFailWithError: CLError(.locationUnknown))
        source.locationManager(manager, didFailWithError: CLError(.network))
        let fix = UserFix(coordinate: Coordinate(latitude: 35, longitude: 135), accuracyMeters: 12)
        #expect(events == [.access(.allowed), .fix(fix), .failure])
    }

    @Test func oldAndInvalidPositionsAreIgnored() {
        #expect(UserFix(Self.location(accuracy: 12)) != nil)
        #expect(UserFix(Self.location(accuracy: -1)) == nil)
        #expect(UserFix(Self.location(accuracy: 12, age: 3600)) == nil)
    }

    @Test func smallMovesDoNotCountAsANewPosition() {
        let here = LocationFixtures.nara
        let step = UserFix(coordinate: Coordinate(latitude: 34.68032, longitude: 135.8190), accuracyMeters: 10)
        let walk = UserFix(coordinate: Coordinate(latitude: 34.6805, longitude: 135.8190), accuracyMeters: 10)
        let sharper = UserFix(coordinate: here.coordinate, accuracyMeters: 4)
        #expect(here.changes(nil))
        #expect(!step.changes(here))
        #expect(walk.changes(here))
        #expect(sharper.changes(here))
        #expect(LocationFixtures.approximate.changes(here))
    }

    @Test func askingWaitsForTheAnswerBeforeReadingThePosition() {
        let source = FakeLocationSource()
        let model = LocationModel(source: source)
        model.start()
        #expect(source.asks == 0)
        model.request()
        #expect(source.asks == 1)
        #expect(source.starts == 0)
        source.onEvent?(.access(.allowed))
        #expect(source.starts == 1)
        source.onEvent?(.fix(LocationFixtures.nara))
        source.onEvent?(.fix(LocationFixtures.nara))
        #expect(model.fix == LocationFixtures.nara)
        source.onEvent?(.failure)
        #expect(model.failures == 1)
        #expect(model.fix == LocationFixtures.nara)
        model.stop()
        #expect(source.stops == 1)
    }

    @Test func aPositionThatTakesTooLongCountsAsAFailure() async throws {
        let source = FakeLocationSource()
        let model = LocationModel(source: source, patience: .milliseconds(100))
        model.request()
        try await Task.sleep(for: .milliseconds(300))
        #expect(model.failures == 0)
        source.onEvent?(.access(.allowed))
        #expect(model.failures == 0)
        try await Task.sleep(for: .milliseconds(300))
        #expect(model.failures == 1)
        source.onEvent?(.fix(LocationFixtures.nara))
        model.request()
        try await Task.sleep(for: .milliseconds(300))
        #expect(model.failures == 1)
    }

    @Test(arguments: [LocationEvent.fix(LocationFixtures.nara), .access(.denied)])
    func anAnswerInTimeIsNotAFailure(event: LocationEvent) async throws {
        let source = FakeLocationSource(.allowed)
        let model = LocationModel(source: source, patience: .milliseconds(100))
        model.request()
        source.onEvent?(event)
        try await Task.sleep(for: .milliseconds(300))
        #expect(model.failures == 0)
    }

    @Test func leavingTheMapStopsWaitingForThePosition() async throws {
        let model = LocationModel(source: FakeLocationSource(.allowed), patience: .milliseconds(100))
        model.start()
        model.stop()
        try await Task.sleep(for: .milliseconds(300))
        #expect(model.failures == 0)
    }

    @Test func takingThePermissionBackForgetsThePosition() {
        let source = FakeLocationSource(.allowed)
        let model = LocationModel(source: source)
        model.request()
        #expect(source.asks == 0)
        source.onEvent?(.fix(LocationFixtures.nara))
        source.onEvent?(.access(.denied))
        #expect(model.access == .denied)
        #expect(model.fix == nil)
        #expect(source.starts == 1)
    }

    @Test func aStoppedModelDoesNotReadThePositionWhenAllowedLater() {
        let source = FakeLocationSource()
        let model = LocationModel(source: source)
        source.onEvent?(.access(.allowed))
        #expect(model.access == .allowed)
        #expect(source.starts == 0)
    }

    @Test(arguments: [
        (4.0, TravelDistance.meters(0)), (424, .meters(420)), (994, .meters(990)), (996, .roughKilometers(1)),
        (1240, .roughKilometers(1.2)), (9960, .roughKilometers(10)), (370_400, .roughKilometers(370)),
    ])
    func distancesAreRoundedToWhatHelps(meters: Double, distance: TravelDistance) {
        #expect(TravelDistance.away(meters) == distance)
    }

    @Test func distancesAreLeftOutWhenTheyWouldMislead() {
        let narayama = Coordinate(latitude: 34.710697, longitude: 135.810489)
        let nara = Coordinate(latitude: 34.680661, longitude: 135.819022)
        #expect(TravelDistance.from(LocationFixtures.nara, to: nara) == .meters(40))
        #expect(TravelDistance.from(LocationFixtures.approximate, to: nara) == nil)
        #expect(TravelDistance.from(LocationFixtures.approximate, to: narayama) == .roughKilometers(3.5))
        #expect(TravelDistance.from(LocationFixtures.saoPaulo, to: narayama) == nil)
        #expect(TravelDistance.from(nil, to: narayama) == nil)
        #expect(TravelDistance.from(LocationFixtures.nara, to: nil) == nil)
    }

    @Test func theAlertOpensTheSettingsAndCloses() async throws {
        let notice = Box<LocationNotice?>(.off)
        let opened = Box<URL?>(nil)
        let alert = LocationAlert(
            notice: notice.binding,
            openURL: OpenURLAction { url in
                opened.value = url
                return .handled
            }
        )
        alert.openSettings()
        #expect(opened.value?.absoluteString == UIApplication.openSettingsURLString)
        alert.dismiss()
        #expect(notice.value == nil)
        for shown in [LocationNotice.off, .far, .unknown] {
            let window = try Host.show(
                Color.clear.modifier(LocationAlert(notice: .constant(shown), openURL: alert.openURL)))
            try await Host.settle()
            window.isHidden = true
        }
    }

    @Test func aNoticeIsShownUntilItIsDismissed() {
        var notice: LocationNotice? = .far
        #expect(notice.isShown)
        notice.isShown = true
        #expect(notice == .far)
        notice.isShown = false
        #expect(notice == nil)
        #expect(!notice.isShown)
    }

    static func location(accuracy: Double, age: TimeInterval = 0) -> CLLocation {
        CLLocation(
            coordinate: CLLocationCoordinate2D(latitude: 35, longitude: 135), altitude: 0,
            horizontalAccuracy: accuracy, verticalAccuracy: 0, timestamp: Date(timeIntervalSinceNow: -age)
        )
    }
}
